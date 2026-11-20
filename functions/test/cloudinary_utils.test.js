const assert = require("node:assert/strict");
const test = require("node:test");
const { extractCloudinaryResource } = require("../cloudinary_utils");

const cloudNames = ["kujj9tvr", "ox7jq6oz"];

test("extracts a versioned image public ID without its extension", () => {
  assert.deepEqual(
    extractCloudinaryResource(
      "https://res.cloudinary.com/kujj9tvr/image/upload/v1712345678/profiles/jane.jpg",
      cloudNames,
    ),
    {
      cloudName: "kujj9tvr",
      resourceType: "image",
      publicId: "profiles/jane",
    },
  );
});

test("preserves extensions in raw public IDs", () => {
  assert.deepEqual(
    extractCloudinaryResource(
      "https://res.cloudinary.com/ox7jq6oz/raw/upload/v1712345678/chat/files/notes.pdf",
      cloudNames,
    ),
    {
      cloudName: "ox7jq6oz",
      resourceType: "raw",
      publicId: "chat/files/notes.pdf",
    },
  );
});

test("rejects assets outside the configured Cloudinary accounts", () => {
  assert.equal(
    extractCloudinaryResource(
      "https://res.cloudinary.com/other/image/upload/v1234/profile.png",
      cloudNames,
    ),
    null,
  );
});
