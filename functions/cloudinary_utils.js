function extractCloudinaryResource(value, cloudNames) {
  if (typeof value !== "string") return null;

  let url;
  try {
    url = new URL(value);
  } catch {
    return null;
  }

  if (url.hostname !== "res.cloudinary.com") return null;

  const [cloudName, resourceType, deliveryType, ...path] = url.pathname
    .split("/")
    .filter(Boolean);
  if (
    !cloudNames.includes(cloudName) ||
    !["image", "video", "raw"].includes(resourceType) ||
    deliveryType !== "upload"
  ) {
    return null;
  }

  const versionIndex = path.findIndex((part) => /^v\d+$/.test(part));
  const publicIdParts =
    versionIndex === -1 ? path : path.slice(versionIndex + 1);
  if (publicIdParts.length === 0) return null;

  let publicId;
  try {
    publicId = decodeURIComponent(publicIdParts.join("/"));
    if (resourceType !== "raw") publicId = publicId.replace(/\.[^/.]+$/, "");
  } catch {
    return null;
  }
  if (!publicId) return null;

  return { cloudName, resourceType, publicId };
}

module.exports = { extractCloudinaryResource };
