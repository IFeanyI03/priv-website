// Ads are third-party code, so they load only on routes marked `meta: { ads: true }`.
// Pages with PINs, vaults or shared logins must never run them.
const SRC = "https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-2916463404203103";
let loaded = false;

export function guardAds(router) {
    router.beforeEach(to => {
        if (!loaded || to.meta.ads) return;
        // Leaving a page with ads: open the private page fresh, without them.
        const url = new URL(router.resolve(to.fullPath).href, location.origin).href;
        if (location.href === url) location.reload();
        else location.assign(url);
        return new Promise(() => {}); // Hold this navigation while the page changes.
    });
    // Only the page the visit starts on can load ads, so they never join a tab
    // that has already shown a private page.
    router.isReady().then(() => {
        if (!router.currentRoute.value.meta.ads) return;
        loaded = true;
        document.head.append(Object.assign(document.createElement("script"),
            { src: SRC, async: true, crossOrigin: "anonymous" }));
    });
}
