/**
 * Formats occurrences of "password" or "passwords" with the masked hover-reveal effect.
 *
 * @param {string} text
 * @returns {string} HTML string with masked-word spans
 */
export const formatPhrase = (text) => {
    if (!text) return '';
    return text.replace(/passwords?/gi, (match) => {
        return `<span class="masked-word" tabindex="0"><span class="stars">⁕⁕⁕⁕⁕⁕</span><span class="real-word">${match}</span></span>`;
    });
};
