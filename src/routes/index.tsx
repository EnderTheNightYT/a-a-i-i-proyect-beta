import { createFileRoute } from "@tanstack/react-router";
import { lazy, Suspense } from "react";

const GameView = lazy(() => import("@/game/GameView"));
export const Route = createFileRoute("/")({
  ssr: false,
  head: () => ({ meta: [
    { title: "Ars Anima: IL'INCONNU — La torre de los dados eternos" },
    { name: "description", content: "Explora la torre de Ars Anima, combate, fabrica armas y conserva tu progreso. Una aventura retro para PC y Android." },
    { property: "og:title", content: "Ars Anima: IL'INCONNU — Juega en la torre" },
    { property: "og:description", content: "Una aventura retro de combate, exploración y dados eternos." },
    { property: "og:type", content: "website" },
    { name: "twitter:card", content: "summary_large_image" },
  ] }),
  component: Index,
});

function Index() {
  return (
    <Suspense fallback={<div className="boot-screen"><h1 className="title-gothic boot-title">Ars Anima</h1><p className="font-pixel">Abriendo la torre…</p></div>}><GameView /></Suspense>
  );
}
