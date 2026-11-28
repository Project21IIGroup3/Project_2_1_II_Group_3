import { writable, derived } from "svelte/store";
import { eye, connectEye, calibrate } from "./eye";
import { headFromMouse, type Vec2 } from "./projection";

const mouse = writable<Vec2>({ x: 0, y: 0 });
const GAIN = 4;
const clamp = (v: number) => Math.max(-1, Math.min(1, v));

export const head = derived([eye, mouse], ([$eye, $mouse]) =>
	$eye.connected && $eye.tracking
        ? { x: clamp($eye.x * GAIN), y: clamp($eye.y * GAIN), source: "eye" as const }
        : { ...$mouse, source: "mouse" as const }
);

export function initHead(): () => void {
    const onMove = (e: MouseEvent) => {
        mouse.set(headFromMouse(e.clientX, e.clientY, window.innerWidth, window.innerHeight));
    };
    window.addEventListener("mousemove", onMove);

    const stopEye = connectEye();

    return () => {
        window.removeEventListener("mousemove", onMove);
        stopEye();
    };
}

export { calibrate };
