const isDemoSeedEnabled = () => {
  if (
    process.env.NODE_ENV !== 'development' ||
    process.env.PARCELPROOF_ENABLE_DEMO_SEED !== '1'
  ) {
    return false;
  }

  const uri = process.env.MONGODB_URI;
  if (!uri) return true;

  try {
    const hostname = new URL(uri).hostname.replace(/^\[|\]$/g, '').toLowerCase();
    return ['localhost', '127.0.0.1', '::1'].includes(hostname);
  } catch {
    return false;
  }
};

module.exports = { isDemoSeedEnabled };
