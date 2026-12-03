const crypto = require("node:crypto");
const {
  extractCloudinaryResource,
} = require("../functions/cloudinary_utils");

function cloudinaryAccounts() {
  return {
    [process.env.CLOUDINARY_CLOUD_NAME || "kujj9tvr"]: {
      apiKey: process.env.CLOUDINARY_API_KEY,
      apiSecret: process.env.CLOUDINARY_API_SECRET,
    },
    [process.env.CHAT_CLOUDINARY_CLOUD_NAME || "ox7jq6oz"]: {
      apiKey: process.env.CHAT_CLOUDINARY_API_KEY,
      apiSecret: process.env.CHAT_CLOUDINARY_API_SECRET,
    },
  };
}

async function deleteCloudinaryResource(resource) {
  const credentials = cloudinaryAccounts()[resource.cloudName];
  if (!credentials?.apiKey || !credentials.apiSecret) {
    throw new Error(
      `Cloudinary credentials for ${resource.cloudName} are not configured.`,
    );
  }

  const timestamp = Math.floor(Date.now() / 1000).toString();
  const signatureBase = `public_id=${resource.publicId}&timestamp=${timestamp}`;
  const signature = crypto
    .createHash("sha1")
    .update(`${signatureBase}${credentials.apiSecret}`)
    .digest("hex");
  const body = new URLSearchParams({
    api_key: credentials.apiKey,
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
    throw new Error(
      `Cloudinary could not delete media from ${resource.cloudName}.`,
    );
  }

  const result = await response.json();
  if (result.result !== "ok" && result.result !== "not found") {
    throw new Error(
      `Cloudinary could not delete media from ${resource.cloudName}.`,
    );
  }
}

function getCloudinaryResource(url) {
  const accounts = cloudinaryAccounts();
  return extractCloudinaryResource(url, Object.keys(accounts));
}

async function deleteCloudinaryUrls(urls) {
  const resources = new Map();
  for (const url of urls) {
    const resource = getCloudinaryResource(url);
    if (!resource) continue;
    const key = [
      resource.cloudName,
      resource.resourceType,
      resource.publicId,
    ].join("/");
    resources.set(key, resource);
  }

  const resourcesToDelete = [...resources.values()];
  for (let index = 0; index < resourcesToDelete.length; index += 10) {
    await Promise.all(
      resourcesToDelete
        .slice(index, index + 10)
        .map(deleteCloudinaryResource),
    );
  }
}

module.exports = {
  deleteCloudinaryResource,
  deleteCloudinaryUrls,
  getCloudinaryResource,
};
