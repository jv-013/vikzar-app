module.exports = {
  importJWK: async () => {
    throw new Error("jose is intentionally unavailable in unit tests");
  },
  exportSPKI: async () => {
    throw new Error("jose is intentionally unavailable in unit tests");
  },
};
