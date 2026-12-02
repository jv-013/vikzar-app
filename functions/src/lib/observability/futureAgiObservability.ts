import { defineSecret } from "firebase-functions/params";

/** Future AGI Observe credentials. Values are injected by Secret Manager. */
export const FI_API_KEY = defineSecret("FI_API_KEY");
export const FI_SECRET_KEY = defineSecret("FI_SECRET_KEY");

type FutureProvider = {
  getTracer(name: string): {
    startActiveSpan<T>(name: string, callback: (span: {
      setAttribute(key: string, value: string | number | boolean): void;
      recordException(exception: { name: string; message: string }): void;
      end(): void;
    }) => Promise<T>): Promise<T>;
  };
  forceFlush?: () => Promise<void>;
};

let providerPromise: Promise<FutureProvider | null> | undefined;

async function getProvider(): Promise<FutureProvider | null> {
  // Keep local emulators and tests completely offline when the secrets are not
  // injected. This also prevents secret-param warnings during unit tests.
  if (!process.env.FI_API_KEY || !process.env.FI_SECRET_KEY) return null;
  if (providerPromise) return providerPromise;

  providerPromise = (async () => {
    try {
      const core = await import("@traceai/fi-core");
      return core.register({
        projectName: "vikzar-raz",
        projectType: core.ProjectType.OBSERVE,
        batch: true,
        // RAZ traces should retain timing and model metadata, never athlete
        // prompts, answers, injury notes, or live telemetry values.
        traceConfig: {
          hideInputs: true,
          hideOutputs: true,
          hideErrorDetails: true,
          piiRedaction: true,
        },
      }) as unknown as FutureProvider;
    } catch (error) {
      providerPromise = undefined;
      console.warn("future_agi_observability_unavailable", {
        errorType: error instanceof Error ? error.name : "unknown",
      });
      return null;
    }
  })();

  return providerPromise;
}

/**
 * Adds a privacy-redacted Future AGI span when credentials are configured.
 * Observability failures never fail a player or coach request.
 */
export async function withFutureAgiSpan<T>(
  name: string,
  attributes: Record<string, string | number | boolean>,
  work: () => Promise<T>
): Promise<T> {
  const provider = await getProvider();
  if (!provider) return work();

  let callbackEntered = false;
  let result: T;
  try {
    result = await provider.getTracer("vikzar").startActiveSpan(name, async (span) => {
      callbackEntered = true;
      for (const [key, value] of Object.entries(attributes)) {
        try {
          span.setAttribute(key, value);
        } catch {
          // Telemetry must never interrupt the product path.
        }
      }
      try {
        return await work();
      } catch (error) {
        try {
          span.recordException({
            name: error instanceof Error ? error.name : "unknown",
            message: "redacted",
          });
        } catch {
          // Preserve the original application error if tracing is unhealthy.
        }
        throw error;
      } finally {
        try {
          span.end();
        } catch {
          // Preserve the application result if tracing is unhealthy.
        }
      }
    });
  } catch (error) {
    // If the application callback ran, preserve its original failure. Only
    // fall back when Future AGI itself failed before invoking application work.
    if (callbackEntered) throw error;
    return work();
  }
  try {
    await provider.forceFlush?.();
  } catch (error) {
    console.warn("future_agi_flush_failed", {
      errorType: error instanceof Error ? error.name : "unknown",
    });
  }
  return result;
}
