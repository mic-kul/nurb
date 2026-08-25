export type AboutInfo = {
  appVersion: string;
  nurbVersion: string;
  occtVersion: string | null;
  /// The OS and its version as one phrase: "macOS 15.2", "Omarchy 7.1.8-arch1-3".
  os: string;
  arch: string;
};

/// What a bug report needs to place a version: the same block in the about
/// box's "copy debug info" and in a failed setup's report link.
export function debugInfo(about: AboutInfo): string {
  return [
    `app ${about.appVersion}`,
    `CAD engine ${about.nurbVersion}`,
    about.occtVersion ? `OCCT ${about.occtVersion}` : null,
    `${about.os} (${about.arch})`,
  ]
    .filter(Boolean)
    .join("\n");
}

const REPORT_URL = "https://github.com/Shpigford/nurb/issues/new";
const TRUNCATED = "\n\n[error truncated]";

export const REPORT_URL_MAX_LENGTH = 6_000;

export function setupReportUrl(version: string, error: string): string {
  const params = new URLSearchParams({
    template: "bug_report.yml",
    surface: "Desktop app",
    version,
    "what-happened": "First-launch setup failed with the error below.",
    steps: "1. Open the app",
    output: error,
  });
  const build = () => `${REPORT_URL}?${params}`;
  if (build().length <= REPORT_URL_MAX_LENGTH) return build();

  // GitHub rejects oversized issue URLs. Find the longest Unicode-safe prefix
  // that still leaves room for every field after URL encoding.
  const characters = Array.from(error);
  let low = 0;
  let high = characters.length;
  while (low < high) {
    const middle = Math.ceil((low + high) / 2);
    params.set("output", characters.slice(0, middle).join("") + TRUNCATED);
    if (build().length <= REPORT_URL_MAX_LENGTH) low = middle;
    else high = middle - 1;
  }
  params.set("output", characters.slice(0, low).join("") + TRUNCATED);
  return build();
}
