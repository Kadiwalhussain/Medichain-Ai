process.env.NEXTAUTH_SECRET ??= "test-nextauth-secret-pr2a-do-not-use";
process.env.DATABASE_URL ??=
  "postgresql://postgres:postgres@127.0.0.1:5432/medichain_test";
if (process.env.MOBILE_BEARER_AUTH === undefined) {
  delete process.env.MOBILE_BEARER_AUTH;
}
