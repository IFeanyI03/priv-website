import { randomShape } from "./shapes.js";

const saved = new Map();

// One shape for each letter, evenly spaced across the width of the word.
const mask = (word) => {
    const used = [];
    const letters = [...word].map((letter, i) => `<span style="--i:${i}">${letter}</span>`).join("");
    const shapes = [...word].map((_, i) => {
        used.push(randomShape(used));
        return `<i style="clip-path:${used[i]};--i:${i}"></i>`;
    }).join("");
    return `<span class="masked-word" tabindex="0"><span class="sr-only">${word}</span><span class="letters" aria-hidden="true">${letters}</span><span class="mask" aria-hidden="true">${shapes}</span></span>`;
};

/**
 * Hides "password" or "passwords" behind the PIN screen's shapes until hovered or focused.
 * Each text keeps its shapes for the visit, so they don't change on every redraw.
 *
 * @param {string} text
 * @returns {string} HTML string with masked-word spans
 */
export const formatPhrase = (text) => {
    if (!text) return "";
    if (!saved.has(text)) saved.set(text, text.replace(/passwords?/gi, mask));
    return saved.get(text);
};
