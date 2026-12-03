const assert = require("node:assert/strict");
const { test } = require("node:test");
const { getCloudinaryResource } = require("../server/cloudinary_cleanup");

test("parses uploaded Cloudinary image and video URLs", () => {
  assert.deepEqual(
    getCloudinaryResource(
      "https://res.cloudinary.com/kujj9tvr/image/upload/v123/users/alex/photo.jpg",
    ),
    {
      cloudName: "kujj9tvr",
      resourceType: "image",
      publicId: "users/alex/photo",
    },
  );
  assert.deepEqual(
    getCloudinaryResource(
      "https://res.cloudinary.com/ox7jq6oz/video/upload/v456/video.mp4",
    ),
    {
      cloudName: "ox7jq6oz",
      resourceType: "video",
      publicId: "video",
    },
  );
});

test("rejects URLs that do not refer to an app Cloudinary upload", () => {
  assert.equal(
    getCloudinaryResource("https://example.com/image.jpg"),
    null,
  );
  assert.equal(
    getCloudinaryResource(
      "https://res.cloudinary.com/unknown/image/upload/v123/photo.jpg",
    ),
    null,
  );
});
