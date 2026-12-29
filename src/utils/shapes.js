import "./shapeSet.js";

export const { circle, shapes, randomShape, iconShape } = globalThis.priveShapes;

// The loading indicator: one shape that turns and morphs at random until stopped.
export function morph(element) {
    let step = 0;
    element.style.clipPath = circle;
    const next = () => {
        element.style.clipPath = randomShape([element.style.clipPath, circle]);
        element.style.rotate = ++step * 90 + "deg";
    };
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
        element.style.clipPath = iconShape();
        return () => {};
    }
    requestAnimationFrame(next);
    const timer = setInterval(next, 500);
    return () => clearInterval(timer);
}
