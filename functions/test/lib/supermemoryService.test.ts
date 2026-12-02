import { addMemoryDocument, searchMemories } from "../../src/lib/memory/supermemoryService";

describe("supermemoryService", () => {
  const originalEnabled = process.env.RAZ_SUPERMEMORY_ENABLED;
  const originalKey = process.env.SUPERMEMORY_API_KEY;

  beforeEach(() => {
    process.env.RAZ_SUPERMEMORY_ENABLED = "true";
    process.env.SUPERMEMORY_API_KEY = "test-key";
    jest.restoreAllMocks();
  });

  afterEach(() => {
    if (originalEnabled == null) delete process.env.RAZ_SUPERMEMORY_ENABLED;
    else process.env.RAZ_SUPERMEMORY_ENABLED = originalEnabled;
    if (originalKey == null) delete process.env.SUPERMEMORY_API_KEY;
    else process.env.SUPERMEMORY_API_KEY = originalKey;
  });

  it("uses current v4 search and containerTag isolation", async () => {
    const fetchMock = jest.spyOn(global, "fetch").mockResolvedValue(
      new Response(JSON.stringify({ results: [{ memory: "left ankle improving" }] }), {
        status: 200,
        headers: { "content-type": "application/json" },
      }),
    );

    await expect(
      searchMemories({ namespace: "athlete_player-1", query: "ankle", limit: 3 }),
    ).resolves.toEqual(["left ankle improving"]);
    expect(fetchMock).toHaveBeenCalledWith(
      "https://api.supermemory.ai/v4/search",
      expect.objectContaining({
        method: "POST",
        headers: expect.objectContaining({ Authorization: "Bearer test-key" }),
        body: JSON.stringify({
          q: "ankle",
          containerTag: "athlete_player-1",
          searchMode: "memories",
          limit: 3,
        }),
      }),
    );
  });

  it("writes new memories through v3 documents with the same containerTag", async () => {
    const fetchMock = jest.spyOn(global, "fetch").mockResolvedValue(
      new Response("{}", { status: 200 }),
    );

    await expect(
      addMemoryDocument({ namespace: "team_team-1", content: "Session note" }),
    ).resolves.toBe(true);
    expect(fetchMock).toHaveBeenCalledWith(
      "https://api.supermemory.ai/v3/documents",
      expect.objectContaining({
        method: "POST",
        body: JSON.stringify({ content: "Session note", containerTag: "team_team-1" }),
      }),
    );
  });
});
