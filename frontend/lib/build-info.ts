import { execFileSync } from "node:child_process";

export const sourceUrl = "https://github.com/cam-codes/ChessLab";

function readGit(...args: string[]) {
  try {
    return execFileSync("git", args, {
      encoding: "utf8",
      stdio: ["ignore", "pipe", "ignore"],
    }).trim();
  } catch {
    return "";
  }
}

// Local development can read Git directly. Container builds supply these values.
const localGit = process.env.CHESSLAB_GIT_COMMIT
  ? null
  : {
      commit: readGit("rev-parse", "HEAD"),
      tag: readGit("describe", "--tags", "--exact-match", "HEAD"),
      latestTag: readGit("describe", "--tags", "--abbrev=0", "HEAD"),
    };

export function getBuildInfo() {
  return {
    commit: process.env.CHESSLAB_GIT_COMMIT || localGit?.commit || "local",
    tag: process.env.CHESSLAB_GIT_TAG || localGit?.tag || null,
    latestTag: process.env.CHESSLAB_LATEST_TAG || localGit?.latestTag || null,
    sourceUrl,
  };
}
