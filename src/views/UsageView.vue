<template>
    <div class="page">
        <PageHeader title="How to use Privé">From setup to sharing, one step at a time.</PageHeader>

        <ol>
            <li v-for="(step, i) in steps" :id="`step-${i + 1}`" :key="step.title" class="step">
                <h2>
                    <button :aria-expanded="open.has(i + 1)" :aria-controls="`step-${i + 1}-body`" @click="toggle(i + 1)">
                        <span class="number">{{ i + 1 }}</span>
                        <span class="flex-1">{{ step.title }}</span>
                        <span class="icon arrow">expand_more</span>
                    </button>
                </h2>
                <div v-if="open.has(i + 1)" :id="`step-${i + 1}-body`" class="body">
                    <p v-for="text in step.text" :key="text" v-html="text"></p>
                    <p v-if="step.tip" class="tip"><span class="icon">info</span><span v-html="step.tip"></span></p>
                    <div class="shots">
                        <figure v-for="shot in step.shots" :key="shot.name" :class="{ wide: shot.wide }">
                            <picture>
                                <source :srcset="`/guide/${shot.name}-dark.webp`" media="(prefers-color-scheme: dark)" />
                                <img :src="`/guide/${shot.name}-light.webp`" :alt="shot.alt" :width="shot.wide ? 960 : 360" :height="shot.wide ? 540 : 600" />
                            </picture>
                            <figcaption>{{ shot.caption }}</figcaption>
                        </figure>
                    </div>
                </div>
            </li>
        </ol>
    </div>
</template>

<script setup>
import { reactive } from "vue";
import { useHead } from "@unhead/vue";
import PageHeader from "../components/PageHeader.vue";

useHead({
    title: "Usage Guide",
    meta: [
        {
            name: "description",
            content: "Step-by-step guide to using the Privé password manager browser extension.",
        },
    ],
});

const steps = [
    {
        title: "Pin Privé to your toolbar",
        text: ["Click the <b>puzzle piece</b> at the top right of Chrome, find <b>Privé</b> in the list, then click the <b>pin</b> beside it. The Privé icon now stays next to your address bar."],
        shots: [{ name: "pin", wide: true, alt: "Chrome’s extensions list with the pin beside Privé", caption: "Click the pin beside Privé" }],
    },
    {
        title: "Sign in with Google",
        text: ["Click the Privé icon, then <b>Sign in with Google</b> and choose your account. Privé uses it to know whose vault to open and to sync your encrypted logins."],
        shots: [{ name: "sign-in", alt: "Privé’s welcome screen with a Sign in with Google button", caption: "Sign in to start" }],
    },
    {
        title: "Create your Master PIN",
        text: ["Choose four digits. Each one turns a circle into a random shape, so nobody can read your PIN from the screen. Then click <b>Create vault</b>."],
        tip: "Keep this PIN safe. Privé can’t reset it. If you forget it, you lose your saved logins.",
        shots: [{ name: "create-pin", alt: "The Create your PIN screen with two digits entered", caption: "Each digit becomes a shape" }],
    },
    {
        title: "Turn on fingerprint or face unlock",
        text: [
            "Click the <b>gear icon</b> to open Settings, then switch on <b>Biometric unlock</b>. Enter your Master PIN, then follow the prompts on your device. You may be asked to confirm twice.",
            "Your passkeys are listed under the switch. Each is named after the device it was made on. You can add another, remove one, or switch biometric unlock off.",
        ],
        tip: "This needs a device or security key that supports it. Your Master PIN always works too.",
        shots: [
            { name: "biometrics-pin", alt: "The Set up biometrics pop-up asking for the Master PIN", caption: "Confirm with your PIN" },
            { name: "biometrics-on", alt: "Settings with Biometric unlock on and one passkey listed", caption: "Biometric unlock is on" },
        ],
    },
    {
        title: "Unlock your vault",
        text: ["Click the Privé icon. Use your fingerprint, face or screen lock when your device asks, or type your Master PIN. If you cancel, click <b>Unlock with passkey</b> to try again."],
        tip: "Three wrong PINs mean a 5-minute wait, and each wrong PIN after that means a longer one. If you know your PIN, click <b>Ask for help</b> to try again sooner.",
        shots: [
            { name: "unlock", alt: "The lock screen with an Unlock with passkey button", caption: "Use a passkey or your PIN" },
            { name: "vault", alt: "The Passwords page listing saved logins", caption: "Your vault, unlocked" },
        ],
    },
    {
        title: "Save a login",
        text: ["Go to a site’s login page with your vault unlocked and type your username and password. A <b>Save</b> button appears inside the password box. Click it. Privé encrypts the login and adds it to your vault."],
        shots: [
            { name: "save", wide: true, alt: "A login form with Privé’s Save button inside the password box", caption: "Click Save in the password box" },
            { name: "saved", wide: true, alt: "A Login saved message at the bottom of the page", caption: "Privé confirms it’s saved" },
        ],
    },
    {
        title: "Fill in a login",
        text: [
            "On a site you’ve saved, click the <b>Privé button</b> inside the password box. If you have more than one account there, pick one from the list. Privé fills in the form and signs you in.",
            "You can also open Privé and click a login while you’re on its site.",
        ],
        tip: "Privé won’t fill in forms for changing a password, so your current one stays safe.",
        shots: [{ name: "fill", wide: true, alt: "A card with two saved accounts to choose from", caption: "Pick an account" }],
    },
    {
        title: "Find, edit or delete a login",
        text: ["Click the <b>search button</b> at the top and type a site or username. Use the <b>three dots</b> beside a login to share, edit or delete it. Deleting and showing a password both ask for your PIN or passkey."],
        shots: [
            { name: "search", alt: "Search open with matching logins", caption: "Search your logins" },
            { name: "menu", alt: "The Share, Edit and Delete menu beside a login", caption: "Share, edit or delete" },
            { name: "edit", alt: "The Edit login page", caption: "Change the details" },
        ],
    },
    {
        title: "Share a login",
        text: ["Click the three dots beside a login, then <b>Share</b>. Privé copies a private link for you to send. Your Master PIN is never part of it."],
        tip: "The link works for 10 minutes. After that, share the login again to get a new one.",
        shots: [{ name: "share", alt: "The Link copied to clipboard message in Privé", caption: "The link is ready to paste" }],
    },
    {
        title: "Open a link someone sent you",
        text: ["Open the link in a browser with Privé installed and unlocked, then click <b>Save to vault</b>. The login appears in your vault under <b>Shared with me</b>."],
        shots: [{ name: "receive", wide: true, alt: "The Save this login? question on the share page", caption: "Click Save to vault" }],
    },
    {
        title: "See who has access",
        text: ["Open <b>Shared</b> to see every link you’ve made and how many people have used it. Click a link to see their names and remove someone. Use the <b>bin icon</b> to revoke the link for everyone."],
        shots: [
            { name: "shared", alt: "The Shared page with one link that one person can use", caption: "Your shared links" },
            { name: "manage", wide: true, alt: "The Manage access page listing one person", caption: "Remove people one at a time" },
        ],
    },
    {
        title: "Lock Privé and change your settings",
        text: [
            "Click the <b>lock icon</b> in the top bar to lock your vault straight away. Click the <b>gear icon</b> for Settings, where you can choose how soon it locks by itself, pick a light or dark theme, or log out.",
            "To remove your account for good, read <a href=\"/delete-account\">Delete your account</a> first.",
        ],
        shots: [
            { name: "settings", alt: "The Settings page", caption: "Everything in one place" },
            { name: "auto-lock", alt: "The Lock after choices, from 1 to 60 minutes", caption: "Choose when it locks" },
        ],
    },
];

// Several steps can be open at once.
const open = reactive(new Set([1]));
const toggle = (n) => { if (!open.delete(n)) open.add(n); };
</script>

<style scoped>
.step { position: relative; padding: 0 0 12px 60px; scroll-margin-top: 110px; }
.step:not(:last-child)::before { content: ""; position: absolute; top: 48px; bottom: 0; left: 21px; width: 2px; background: var(--outline-variant); }
h2 button { display: flex; align-items: center; gap: 16px; width: 100%; min-height: 44px; border-radius: 12px; font-size: clamp(22px, 1.9vw, 28px); font-weight: 700; line-height: 1.2; letter-spacing: -.02em; text-align: left; cursor: pointer; }
.number { position: absolute; left: 0; display: grid; place-items: center; width: 44px; height: 44px; border-radius: 50%; background: var(--secondary-container); color: var(--on-secondary-container); font-size: 17px; letter-spacing: 0; transition: background .2s, color .2s; }
[aria-expanded="true"] .number { background: var(--primary); color: var(--on-primary); }
.arrow { font-size: 28px; color: var(--on-surface-variant); transition: rotate var(--spring); }
[aria-expanded="true"] .arrow { rotate: 180deg; }
.body { padding: 10px 0 36px; color: var(--on-surface-variant); }
.body p { max-width: 44em; margin-bottom: 14px; font-size: 18px; }
.body :deep(b) { color: var(--on-surface); font-weight: 600; }
.body :deep(a) { color: var(--on-surface); font-weight: 600; text-decoration: underline; text-underline-offset: 4px; }
.tip { display: flex; gap: 12px; padding: 16px 18px; border-radius: 20px; background: var(--secondary-container); color: var(--on-secondary-container); font-size: 16px !important; }
.shots { display: flex; flex-wrap: wrap; justify-content: center; gap: 20px; margin-top: 24px; padding: clamp(16px, 2.6vw, 36px); border-radius: 28px; background: var(--surface-container-high); }
figure { flex: 0 1 300px; }
figure.wide { flex: 1 1 100%; max-width: 960px; }
img { width: 100%; height: auto; border-radius: 20px; box-shadow: var(--float); }
figcaption { margin-top: 12px; font-size: 15px; font-weight: 600; text-align: center; }
@media (max-width: 640px) {
    .step { padding-left: 0; }
    .step::before { display: none; }
    .number { position: static; flex: none; }
}
</style>
