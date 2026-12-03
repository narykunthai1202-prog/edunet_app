const { cert, getApps, initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore } = require("firebase-admin/firestore");

function getServiceAccount() {
  const value = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!value) {
    throw new Error("FIREBASE_SERVICE_ACCOUNT is not configured.");
  }

  try {
    return JSON.parse(value);
  } catch (error) {
    throw new Error("FIREBASE_SERVICE_ACCOUNT must contain valid JSON.", {
      cause: error,
    });
  }
}

if (getApps().length === 0) {
  initializeApp({ credential: cert(getServiceAccount()) });
}

module.exports = {
  auth: getAuth(),
  db: getFirestore(),
};
