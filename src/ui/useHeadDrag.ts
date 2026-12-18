import { useRef, type PointerEvent } from "react";

/**
 * 표의 제목 줄(thead)을 마우스로 잡고 좌우로 끌면 표가 가로로 움직인다.
 * 가로 스크롤 막대가 긴 표의 맨 아래에 있어 쓰기 어려운 표에 쓴다. <thead {...useHeadDrag()}>
 * 손가락(터치)은 브라우저의 원래 스크롤을 그대로 쓴다.
 */
export function useHeadDrag() {
  const drag = useRef<{ x: number; left: number; wrap: HTMLElement } | null>(null);
  const end = (e: PointerEvent<HTMLElement>) => {
    if (!drag.current) return;
    drag.current = null;
    e.currentTarget.classList.remove("dragging");
  };
  return {
    className: "head-drag",
    title: "좌우로 끌면 표가 움직입니다",
    onPointerDown: (e: PointerEvent<HTMLElement>) => {
      if (e.pointerType === "touch" || e.button !== 0 || (e.target as HTMLElement).closest("input, button, a")) return;
      const wrap = e.currentTarget.closest<HTMLElement>(".tablewrap");
      if (!wrap || wrap.scrollWidth <= wrap.clientWidth) return;
      drag.current = { x: e.clientX, left: wrap.scrollLeft, wrap };
      e.currentTarget.setPointerCapture(e.pointerId);
      e.currentTarget.classList.add("dragging");
    },
    onPointerMove: (e: PointerEvent<HTMLElement>) => {
      const g = drag.current;
      if (g) g.wrap.scrollLeft = g.left - (e.clientX - g.x);
    },
    onPointerUp: end,
    onPointerCancel: end,
    onLostPointerCapture: end,
  };
}
