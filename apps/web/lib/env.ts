function required(name: string) {
  const value = process.env[name];
  if (!value) {
    throw new Error(`${name} is missing. Add it to .env.local.`);
  }
  return value;
}

// Ordinary environment variables. neon.ts only provisions the current host.
export const env = {
  databaseUrl: required("DATABASE_URL"),
  auth: {
    baseUrl: required("NEON_AUTH_BASE_URL"),
  },
  storage: {
    accessKeyId: required("AWS_ACCESS_KEY_ID"),
    secretAccessKey: required("AWS_SECRET_ACCESS_KEY"),
    endpoint: required("AWS_ENDPOINT_URL_S3"),
    region: required("AWS_REGION"),
  },
};

export function authCookieSecret() {
  return required("NEON_AUTH_COOKIE_SECRET");
}
