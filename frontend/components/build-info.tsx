import { getBuildInfo } from "@/lib/build-info";

export function BuildInfo() {
  const { commit, tag, latestTag, sourceUrl } = getBuildInfo();
  const commitUrl = `${sourceUrl}/commit/${encodeURIComponent(commit)}`;

  return (
    <footer className="flex flex-wrap items-start justify-center gap-x-4 gap-y-2 px-6 py-4 text-sm text-stone-600">
      <a className="underline underline-offset-4" href={sourceUrl}>
        Source code
      </a>
      <details>
        <summary className="cursor-pointer">Build information</summary>
        <dl className="mt-2 grid grid-cols-[auto_auto] gap-x-3 gap-y-1">
          <dt>Commit</dt>
          <dd>
            {commit === "local" ? (
              commit
            ) : (
              <a className="underline" href={commitUrl} title={commit}>
                {commit.slice(0, 12)}
              </a>
            )}
          </dd>
          <dt>Tag</dt>
          <dd>{tag || "Unreleased"}</dd>
          <dt>Latest tag</dt>
          <dd>{latestTag || "None"}</dd>
        </dl>
        <a className="mt-2 inline-block underline" href="/api/build-info">
          Build info API
        </a>
      </details>
    </footer>
  );
}
