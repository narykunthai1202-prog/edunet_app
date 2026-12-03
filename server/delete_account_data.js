const { FieldValue } = require("firebase-admin/firestore");
const { deleteCloudinaryUrls } = require("./cloudinary_cleanup");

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

async function commitWrites(db, writes) {
  for (let index = 0; index < writes.length; index += 400) {
    const batch = db.batch();
    for (const write of writes.slice(index, index + 400)) write(batch);
    await batch.commit();
  }
}

async function collectAccountMedia(db, uid) {
  const userSnapshot = await db.collection("users").doc(uid).get();
  const [ownedPosts, authoredMessages, allPosts] = await Promise.all([
    db.collection("posts").where("userId", "==", uid).get(),
    db.collectionGroup("messages").where("senderId", "==", uid).get(),
    db.collection("posts").get(),
  ]);
  const urls = new Set();
  collectCloudinaryUrls(userSnapshot.data(), urls);

  for (const post of ownedPosts.docs) {
    const data = post.data();
    collectCloudinaryUrls(data.imageUrls, urls);
    collectCloudinaryUrls(data.imageUrl, urls);
    collectCloudinaryUrls(data.videoUrl, urls);
    collectOwnedCommentUrls(data.comments, uid, urls);
  }
  for (const post of allPosts.docs) {
    collectOwnedCommentUrls(post.data().comments, uid, urls);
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
      collectCloudinaryUrls(data[field], urls);
    }
    if (["image", "video", "audio", "file", "voice"].includes(data.type)) {
      collectCloudinaryUrls(data.text, urls);
    }
  }
  return urls;
}

async function deleteFirebaseAccountData(db, uid) {
  const userRef = db.collection("users").doc(uid);
  const [
    ownedPosts,
    posts,
    authoredMessages,
    chats,
    users,
    sentNotifications,
    receivedNotifications,
    reports,
  ] = await Promise.all([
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
  await commitWrites(db, writes);
  await db.recursiveDelete(userRef);
}

async function deleteAccountData(db, uid) {
  const urls = await collectAccountMedia(db, uid);
  await deleteCloudinaryUrls(urls);
  await deleteFirebaseAccountData(db, uid);
}

module.exports = { deleteAccountData };
