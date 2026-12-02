import { LlmMessage, LlmProvider } from "./llmProvider";

/**
 * Sarvam LLM Provider for RAZ OS (current v2 OpenAI-compatible endpoint).
 *
 * Plugs into Vikzar's Model Router so RAZ can use Sarvam's sovereign models
 * without ever exposing the subscription key to Flutter.
 */
export class SarvamLlmProvider implements LlmProvider {
  constructor(
    private readonly apiKey: string,
    private readonly model = "sarvam-105b-conversations",
  ) {}

  async generateText(messages: LlmMessage[]): Promise<string> {
    const formatted = messages.map((m) => ({
      role: m.role === "system" ? "system" : "user",
      content: m.content,
    }));

    const response = await fetch("https://api.sarvam.ai/v2/chat/completions", {
      method: "POST",
      headers: {
        "api-subscription-key": this.apiKey,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: this.model,
        messages: formatted,
      }),
    });

    if (!response.ok) {
      const err = await response.text().catch(() => "");
      throw new Error(`Sarvam API returned HTTP ${response.status}: ${err.slice(0, 500)}`);
    }

    const data = (await response.json()) as {
      choices?: Array<{ message?: { content?: string } }>;
    };
    return data.choices?.[0]?.message?.content?.trim() || "";
  }

  async *generateTextStream(messages: LlmMessage[], signal?: AbortSignal): AsyncGenerator<string> {
    const fullText = await this.generateText(messages);
    if (signal?.aborted) return;
    yield fullText;
  }
}
