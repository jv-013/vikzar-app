/** @type {import('jest').Config} */
module.exports = {
  preset: "ts-jest",
  testEnvironment: "node",
  roots: ["<rootDir>/src", "<rootDir>/test"],
  testMatch: ["**/*.test.ts"],
  // firebase-admin v14 uses the ESM-only jose package through jwks-rsa.
  // Unit tests do not contact Firebase Auth; keep that network/crypto edge
  // out of Jest while production uses the real package unchanged.
  moduleNameMapper: {
    "^jose$": "<rootDir>/test/jose-shim.js",
  },
  collectCoverageFrom: ["src/**/*.ts"],
};
