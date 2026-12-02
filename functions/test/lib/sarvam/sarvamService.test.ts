import { fetchRazVoiceSessionUrl, SARVAM_APP_ID } from "../../../src/lib/sarvam/sarvamService";

describe("sarvamService", () => {
  const originalFetch = global.fetch;

  afterEach(() => {
    global.fetch = originalFetch;
  });

  it("throws an error when apiKey is empty or undefined", async () => {
    await expect(fetchRazVoiceSessionUrl("")).rejects.toThrow("SARVAM_EMBED_API_KEY is not configured or empty.");
  });

  it("fetches and parses a signed session URL successfully", async () => {
    const mockSignedUrl = "wss://apps.sarvam.ai/api/app-runtime/ws?token=signed_token_123";
    const mockReferenceId = "ref_abc";

    global.fetch = jest.fn().mockResolvedValue({
      ok: true,
      status: 200,
      json: async () => ({
        url: mockSignedUrl,
        reference_id: mockReferenceId,
      }),
    } as Response);

    const result = await fetchRazVoiceSessionUrl("sk_test_mock_key");

    expect(result.url).toBe(mockSignedUrl);
    expect(result.referenceId).toBe(mockReferenceId);
    expect(result.appId).toBe(SARVAM_APP_ID);
    expect(global.fetch).toHaveBeenCalledWith(
      expect.stringContaining("/app-runtime/orgs/"),
      expect.objectContaining({
        method: "GET",
        headers: expect.objectContaining({
          "X-API-Key": "sk_test_mock_key",
        }),
      })
    );
  });

  it("throws informative error when Sarvam API returns an HTTP error code", async () => {
    global.fetch = jest.fn().mockResolvedValue({
      ok: false,
      status: 401,
      text: async () => "Invalid API key format",
    } as Response);

    await expect(fetchRazVoiceSessionUrl("invalid_key")).rejects.toThrow("Sarvam app-runtime returned HTTP 401: Invalid API key format");
  });
});
