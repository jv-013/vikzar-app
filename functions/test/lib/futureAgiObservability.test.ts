import { withFutureAgiSpan } from "../../src/lib/observability/futureAgiObservability";

describe("futureAgiObservability", () => {
  const originalApiKey = process.env.FI_API_KEY;
  const originalSecretKey = process.env.FI_SECRET_KEY;

  afterEach(() => {
    if (originalApiKey === undefined) delete process.env.FI_API_KEY;
    else process.env.FI_API_KEY = originalApiKey;
    if (originalSecretKey === undefined) delete process.env.FI_SECRET_KEY;
    else process.env.FI_SECRET_KEY = originalSecretKey;
  });

  it("is a no-op when Future AGI credentials are not injected", async () => {
    delete process.env.FI_API_KEY;
    delete process.env.FI_SECRET_KEY;

    await expect(
      withFutureAgiSpan("test.span", { "test.value": 1 }, async () => "ok")
    ).resolves.toBe("ok");
  });

  it("does not swallow application failures when disabled", async () => {
    delete process.env.FI_API_KEY;
    delete process.env.FI_SECRET_KEY;

    await expect(
      withFutureAgiSpan("test.span", {}, async () => {
        throw new Error("application failure");
      })
    ).rejects.toThrow("application failure");
  });
});
