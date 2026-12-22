import { Rook } from "@/components/rook";

export default function Home() {
  return (
    <main className="flex min-h-dvh flex-col items-center justify-center px-6 text-center">
      <Rook />
      <h1 className="mt-6 font-serif text-6xl tracking-tight sm:text-7xl">ChessLab</h1>
      <p className="mt-4 text-balance text-lg text-stone-600">
        Game review and training for chess players and coaches.
      </p>
      <a
        className="mt-8 text-sm font-medium text-emerald-800 underline underline-offset-4 hover:text-emerald-950"
        href="/api/health"
      >
        Check API health
      </a>
    </main>
  );
}
