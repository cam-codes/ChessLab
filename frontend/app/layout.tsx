import type { Metadata } from "next";
import type { ReactNode } from "react";
import { BuildInfo } from "@/components/build-info";
import "./globals.css";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "ChessLab",
  description: "Game review and training for chess players and coaches.",
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body className="flex min-h-dvh flex-col bg-stone-50 text-emerald-950 antialiased">
        {children}
        <BuildInfo />
      </body>
    </html>
  );
}
