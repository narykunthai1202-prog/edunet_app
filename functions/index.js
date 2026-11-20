const crypto = require("node:crypto");
const { initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const {
  FieldValue,
  getFirestore,
} = require("firebase-admin/firestore");
const { defineSecret } = require("firebase-functions/params");
const {
  HttpsError,
  onCall,
} = require("firebase-functions/v2/https");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { extractCloudinaryResource } = require("./cloudinary_utils");

initializeApp();

const db = getFirestore();
const REGION = "us-central1";
const EDUNEST_CLOUDINARY_API_KEY = defineSecret(
  "EDUNEST_CLOUDINARY_API_KEY",
);
const EDUNEST_CLOUDINARY_API_SECRET = defineSecret(
  "EDUNEST_CLOUDINARY_API_SECRET",
);
const CHAT_CLOUDINARY_API_KEY = defineSecret("CHAT_CLOUDINARY_API_KEY");
const CHAT_CLOUDINARY_API_SECRET = defineSecret("CHAT_CLOUDINARY_API_SECRET");

const CLOUDINARY_ACCOUNTS = {
  kujj9tvr: {
    apiKey: EDUNEST_CLOUDINARY_API_KEY,
    apiSecret: EDUNEST_CLOUDINARY_API_SECRET,
  },
  ox7jq6oz: {
    apiKey: CHAT_CLOUDINARY_API_KEY,
    apiSecret: CHAT_CLOUDINARY_API_SECRET,
  },
};

function collectCloudinaryUrls(value, urls) {
  if (typeof value === "string") {
    if (value.includes("res.cloudinary.com/")) urls.add(value);
    return;
  }
  if (Array.isArray(value)) {
    for (const item of value) collectCloudinaryUrls(item, urls);
    return;
  }
  if (value && typeof value === "object") {
    for (const item of Object.values(value)) collectCloudinaryUrls(item, urls);
  }
}

function collectOwnedCommentUrls(comments, uid, urls) {
  if (!Array.isArray(comments)) return;

  for (const comment of comments) {
    if (!comment || typeof comment !== "object") continue;
    if (comment.userId === uid) {
      const { replies, ...ownedFields } = comment;
      collectCloudinaryUrls(ownedFields, urls);
    }
    collectOwnedCommentUrls(comment.replies, uid, urls);
  }
}

async function deleteCloudinaryResource(resource) {
  const account = CLOUDINARY_ACCOUNTS[resource.cloudName];
  const apiKey = account.apiKey.value();
  const apiSecret = account.apiSecret.value();
  if (!apiKey || !apiSecret) {
    throw new HttpsError(
      "failed-precondition",
      `Cloudinary credentials for ${resource.cloudName} are not configured.`,
    );
  }

  const timestamp = Math.floor(Date.now() / 1000).toString();
  const signatureBase = `public_id=${resource.publicId}&timestamp=${timestamp}`;
  const signature = crypto
    .createHash("sha1")
    .update(`${signatureBase}${apiSecret}`)
    .digest("hex");
  const body = new URLSearchParams({
    api_key: apiKey,
    public_id: resource.publicId,
    timestamp,
    signature,
  });
  const response = await fetch(
    `https://api.cloudinary.com/v1_1/${resource.cloudName}/${resource.resourceType}/destroy`,
    {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body,
    },
  );

  if (!response.ok) {
    throw new HttpsError(
      "internal",
      `Cloudinary could not delete media from ${resource.cloudName}.`,
    );
  }

  const result = await response.json();
  if (result.result !== "ok" && result.result !== "not found") {
    throw new HttpsError(
      "internal",
      `Cloudinary could not delete media from ${resource.cloudName}.`,
    );
  }
}

function removeUserComments(comments, uid) {
  if (!Array.isArray(comments)) return { comments, changed: false };

  let changed = false;
  const filtered = [];

  for (const comment of comments) {
    if (!comment || typeof comment !== "object") {
      filtered.push(comment);
      continue;
    }
    if (comment.userId === uid) {
      const replies = removeUserComments(comment.replies, uid);
      filtered.push(...(replies.comments || []));
      changed = true;
      continue;
    }

    const updated = { ...comment };
    if (Array.isArray(comment.reactions) && comment.reactions.includes(uid)) {
      updated.reactions = comment.reactions.filter((id) => id !== uid);
      changed = true;
    }
    const replies = removeUserComments(comment.replies, uid);
    if (replies.changed) {
      updated.replies = replies.comments;
      changed = true;
    }
    filtered.push(updated);
  }

  return { comments: filtered, changed };
}

function removeUserMessageReferences(message, uid) {
  const updates = {};
  for (const field of ["seenBy", "deletedFor"]) {
    const values = message[field];
    if (Array.isArray(values) && values.includes(uid)) {
      updates[field] = values.filter((id) => id !== uid);
    }
  }

  const reactions = message.reactions;
  if (
    reactions &&
    typeof reactions === "object" &&
    !Array.isArray(reactions) &&
    Object.hasOwn(reactions, uid)
  ) {
    const updatedReactions = { ...reactions };
    delete updatedReactions[uid];
    updates.reactions = updatedReactions;
  }
  return updates;
}

async function commitWrites(writes) {
  for (let index = 0; index < writes.length; index += 400) {
    const batch = db.batch();
    for (const write of writes.slice(index, index + 400)) write(batch);
    await batch.commit();
  }
}

async function deleteFirebaseAccountData(uid) {
  const userRef = db.collection("users").doc(uid);
  const [
    userSnapshot,
    ownedPosts,
    posts,
    authoredMessages,
    chats,
    users,
    sentNotifications,
    receivedNotifications,
    reports,
  ] = await Promise.all([
    userRef.get(),
    db.collection("posts").where("userId", "==", uid).get(),
    db.collection("posts").get(),
    db.collectionGroup("messages").where("senderId", "==", uid).get(),
    db.collection("chats").where("participants", "array-contains", uid).get(),
    db.collection("users").get(),
    db.collection("notifications").where("senderId", "==", uid).get(),
    db.collection("notifications").where("receiverId", "==", uid).get(),
    db.collection("reports").get(),
  ]);

  const writes = [];
  const ownedPostIds = new Set(ownedPosts.docs.map((doc) => doc.id));
  for (const post of posts.docs) {
    if (ownedPostIds.has(post.id)) {
      writes.push((batch) => batch.delete(post.ref));
      continue;
    }

    const data = post.data();
    const updates = {};
    for (const field of ["likes", "savedBy", "taggedUserIds"]) {
      const values = data[field];
      if (Array.isArray(values) && values.includes(uid)) {
        updates[field] = values.filter((value) => value !== uid);
      }
    }
    const comments = removeUserComments(data.comments, uid);
    if (comments.changed) updates.comments = comments.comments;
    if (Object.keys(updates).length > 0) {
      writes.push((batch) => batch.update(post.ref, updates));
    }
  }

  for (const user of users.docs) {
    if (user.id === uid) continue;

    const data = user.data();
    const updates = {};
    for (const field of ["followers", "following", "blockedUsers"]) {
      const values = data[field];
      if (Array.isArray(values) && values.includes(uid)) {
        updates[field] = values.filter((value) => value !== uid);
      }
    }
    if (Object.keys(updates).length > 0) {
      writes.push((batch) => batch.update(user.ref, updates));
    }

    const blockedRef = user.ref.collection("blocked").doc(uid);
    const blocked = await blockedRef.get();
    if (blocked.exists) writes.push((batch) => batch.delete(blockedRef));
  }

  const notifications = new Map(
    [...sentNotifications.docs, ...receivedNotifications.docs].map((doc) => [
      doc.id,
      doc,
    ]),
  );
  for (const notification of notifications.values()) {
    writes.push((batch) => batch.delete(notification.ref));
  }

  for (const report of reports.docs) {
    const data = report.data();
    if (
      [
        "reporterId",
        "reportedByUserId",
        "reportedId",
        "reportedUserId",
        "targetId",
        "userId",
      ].some((field) => data[field] === uid)
    ) {
      writes.push((batch) => batch.delete(report.ref));
    }
  }

  const groupChatUpdates = [];
  for (const chat of chats.docs) {
    const data = chat.data();
    if (data.isGroup === true) {
      const messages = await chat.ref.collection("messages").get();
      for (const message of messages.docs) {
        const messageData = message.data();
        if (messageData.senderId === uid) continue;

        const updates = removeUserMessageReferences(messageData, uid);
        if (Object.keys(updates).length > 0) {
          writes.push((batch) => batch.update(message.ref, updates));
        }
      }

      const update = {
        participants: FieldValue.arrayRemove(uid),
        adminIds: FieldValue.arrayRemove(uid),
        blockedUsers: FieldValue.arrayRemove(uid),
      };
      if (data.lastSenderId === uid) {
        update.lastMessage = "";
        update.lastMessageTime = FieldValue.delete();
        update.lastSenderId = FieldValue.delete();
      }
      groupChatUpdates.push((batch) => batch.update(chat.ref, update));
    } else {
      await db.recursiveDelete(chat.ref);
    }
  }
  writes.push(...groupChatUpdates);

  for (const message of authoredMessages.docs) {
    writes.push((batch) => batch.delete(message.ref));
  }
  await commitWrites(writes);

  await db.recursiveDelete(userRef);
}

exports.deleteAccountData = onCall(
  {
    region: REGION,
    timeoutSeconds: 540,
    secrets: [
      EDUNEST_CLOUDINARY_API_KEY,
      EDUNEST_CLOUDINARY_API_SECRET,
      CHAT_CLOUDINARY_API_KEY,
      CHAT_CLOUDINARY_API_SECRET,
    ],
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in before deleting your account.");
    }

    const authTime = Number(request.auth.token.auth_time ?? 0);
    if (Date.now() / 1000 - authTime > 5 * 60) {
      throw new HttpsError(
        "failed-precondition",
        "Please re-authenticate before deleting your account.",
      );
    }

    const uid = request.auth.uid;
    const userSnapshot = await db.collection("users").doc(uid).get();
    const ownedPosts = await db
      .collection("posts")
      .where("userId", "==", uid)
      .get();
    const authoredMessages = await db
      .collectionGroup("messages")
      .where("senderId", "==", uid)
      .get();

    const cloudinaryUrls = new Set();
    collectCloudinaryUrls(userSnapshot.data(), cloudinaryUrls);
    for (const post of ownedPosts.docs) {
      const data = post.data();
      collectCloudinaryUrls(data.imageUrls, cloudinaryUrls);
      collectCloudinaryUrls(data.imageUrl, cloudinaryUrls);
      collectOwnedCommentUrls(data.comments, uid, cloudinaryUrls);
    }

    const allPosts = await db.collection("posts").get();
    for (const post of allPosts.docs) {
      collectOwnedCommentUrls(post.data().comments, uid, cloudinaryUrls);
    }
    for (const message of authoredMessages.docs) {
      const data = message.data();
      for (const field of [
        "fileUrl",
        "imageUrl",
        "videoUrl",
        "audioUrl",
        "voiceUrl",
      ]) {
        collectCloudinaryUrls(data[field], cloudinaryUrls);
      }
      if (["image", "video", "audio", "file", "voice"].includes(data.type)) {
        collectCloudinaryUrls(data.text, cloudinaryUrls);
      }
    }

    const resources = new Map();
    for (const url of cloudinaryUrls) {
      const resource = extractCloudinaryResource(
        url,
        Object.keys(CLOUDINARY_ACCOUNTS),
      );
      if (!resource) continue;
      const key = [
        resource.cloudName,
        resource.resourceType,
        resource.publicId,
      ].join("/");
      resources.set(key, resource);
    }
    for (const resource of resources.values()) {
      await deleteCloudinaryResource(resource);
    }

    await deleteFirebaseAccountData(uid);
    await getAuth().deleteUser(uid);
    return { success: true };
  },
);

function preview(message) {
  switch (message.type) {
    case "image":
      return "📷 Photo";
    case "audio":
      return "🎤 Voice message";
    case "sticker":
      return "🙂 Sticker";
    case "poll":
      return `📊 ${message.text || "Poll"}`;
    case "file":
      return `📎 ${message.fileName || "File"}`;
    default:
      return message.text || "";
  }
}

exports.onChatMessage = onDocumentCreated(
  "chats/{chatId}/messages/{msgId}",
  async (event) => {
    const message = event.data && event.data.data();
    if (!message || message.type === "system" || message.isUnsent) return;

    const { chatId } = event.params;
    const chatRef = db.collection("chats").doc(chatId);
    const chat = (await chatRef.get()).data();
    if (!chat) return;

    const senderId = message.senderId;
    const isGroup = chat.isGroup === true;
    const recipients = (chat.participants || []).filter(
      (userId) => userId !== senderId,
    );
    if (recipients.length === 0) return;

    const names = {};
    const nameOf = async (userId) => {
      if (names[userId]) return names[userId];
      const user = (
        await db.collection("users").doc(userId).get()
      ).data() || {};
      names[userId] = (user.name || user.username || "Someone").toString();
      return names[userId];
    };

    const title = isGroup ? chat.groupName || "Group" : await nameOf(senderId);
    const recent = await chatRef
      .collection("messages")
      .orderBy("timestamp", "desc")
      .limit(15)
      .get();

    await Promise.all(
      recipients.map(async (userId) => {
        const userRef = db.collection("users").doc(userId);
        const user = (await userRef.get()).data() || {};
        if ((user.blockedUsers || []).includes(senderId)) return;
        if ((user.mutedChats || []).includes(chatId)) return;

        const tokens = [
          ...new Set([
            ...(user.fcmTokens || []),
            ...(user.fcmToken ? [user.fcmToken] : []),
          ]),
        ];
        if (tokens.length === 0) return;

        const unread = Math.min(Number(chat[`unreadCount_${userId}`] || 1), 5);
        const picked = [];
        for (const doc of recent.docs) {
          const item = doc.data();
          if (item.type === "system" || item.isUnsent) continue;
          if (item.senderId === userId) continue;
          if ((user.blockedUsers || []).includes(item.senderId)) continue;
          if ((item.deletedFor || []).includes(userId)) continue;
          picked.push(item);
          if (picked.length >= unread) break;
        }
        picked.reverse();

        const lines = [];
        for (const item of picked) {
          const text = preview(item);
          lines.push(isGroup ? `${await nameOf(item.senderId)}: ${text}` : text);
        }
        if (lines.length === 0) lines.push(preview(message));

        const result = await require("firebase-admin/messaging")
          .getMessaging()
          .sendEachForMulticast({
            tokens,
            data: {
              chatId,
              title,
              isGroup: String(isGroup),
              lines: JSON.stringify(lines),
            },
            android: { priority: "high" },
            webpush: { headers: { Urgency: "high" } },
          });

        const deadTokens = [];
        result.responses.forEach((response, index) => {
          const code = response.error && response.error.code;
          if (
            code === "messaging/registration-token-not-registered" ||
            code === "messaging/invalid-registration-token"
          ) {
            deadTokens.push(tokens[index]);
          }
        });
        if (deadTokens.length > 0) {
          await userRef.update({
            fcmTokens: FieldValue.arrayRemove(...deadTokens),
          });
        }
      }),
    );
  },
);
