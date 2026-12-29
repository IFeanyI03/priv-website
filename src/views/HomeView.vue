<template>
    <div class="max-w-[1840px] mx-auto px-3 md:px-[clamp(12px,1.7vw,28px)] space-y-4">
        <section class="hero">
            <div class="py-14">
                <h1>
                    <transition name="phrase" mode="out-in">
                        <span :key="phraseIndex" class="block" v-html="formatPhrase(phrases[phraseIndex])"></span>
                    </transition>
                </h1>
                <a
                    href="https://chromewebstore.google.com/detail/ddfeinomekibmkeoekajdeconmeielfh"
                    target="_blank"
                    rel="noopener"
                    class="btn"
                >
                    Add to browser
                </a>
            </div>
            <PopupPreview class="hero-popup" />
        </section>

        <section class="grid gap-4 md:grid-cols-3">
            <article v-for="f in features" :key="f.title" :class="['card', f.tone]">
                <span class="icon !text-[36px]">{{ f.icon }}</span>
                <h2 class="section-title mt-10 mb-2">{{ f.title }}</h2>
                <p class="text-lg" v-html="formatPhrase(f.text)"></p>
            </article>
        </section>

        <section class="grid gap-4 lg:grid-cols-2">
            <article class="card">
                <h2 class="section-title big mb-5">About Privé Extension</h2>
                <p
                    class="mb-8 text-lg text-on-surface-variant"
                    v-html="formatPhrase('Privé is a local-first password vault designed to give you absolute control over your digital keys. By combining military-grade encryption with the convenience of a browser extension, we enable you to:')"
                ></p>
                <ul class="space-y-4 text-lg font-semibold">
                    <li v-for="item in about" :key="item" class="flex items-center gap-4">
                        <span class="avatar !w-8 !h-8"><span class="icon !text-[19px]">check</span></span>{{ item }}
                    </li>
                </ul>
            </article>

            <article class="card">
                <h2 class="section-title big mb-7">Google Data Transparency</h2>
                <div class="space-y-7">
                    <div v-for="item in google" :key="item.title" class="flex gap-5">
                        <span class="avatar"><span class="icon !text-[23px]">{{ item.icon }}</span></span>
                        <div>
                            <h3 class="text-xl font-bold">{{ item.title }}</h3>
                            <p class="text-on-surface-variant" v-html="formatPhrase(item.text)"></p>
                        </div>
                    </div>
                </div>
            </article>
        </section>
    </div>
</template>

<script setup>
import { onMounted, onUnmounted, ref } from "vue";
import { useHead } from "@unhead/vue";
import PopupPreview from "../components/PopupPreview.vue";
import { formatPhrase } from "../utils/formatPhrase.js";

useHead({
  title: 'The Most Secure Password Manager Extension',
  meta: [
    { name: 'description', content: 'Privé is a free, secure password manager extension featuring local zero-knowledge AES encryption. Auto-fill passwords and share credentials securely with one click.' },
    { name: 'keywords', content: 'password manager, secure password manager, free password manager, chrome password extension, local encryption, zero-knowledge vault' }
  ],
  script: [
    {
      type: 'application/ld+json',
      children: JSON.stringify({
        "@context": "https://schema.org",
        "@type": "SoftwareApplication",
        "name": "Privé Extension",
        "operatingSystem": "Chrome, Edge, Brave",
        "applicationCategory": "BrowserExtension, SecurityApplication",
        "offers": {
          "@type": "Offer",
          "price": "0",
          "priceCurrency": "USD"
        },
        "description": "A lightweight, privacy-first password manager. Encrypt your credentials locally with zero-knowledge architecture.",
        "featureList": [
          "Zero-knowledge local AES encryption",
          "Secure credential sharing links",
          "Form auto-fill"
        ]
      })
    }
  ]
});

const phrases = [
    "Password manager that stays true to security.",
    "Share a password link to your friends and family.",
];
const phraseIndex = ref(0);
let timer;
onMounted(() => {
    timer = setInterval(() => { phraseIndex.value = (phraseIndex.value + 1) % phrases.length; }, 4000);
});
onUnmounted(() => clearInterval(timer));

const features = [
    { icon: "lock", title: "Zero-Knowledge", text: "Encryption happens locally. We never see your password data.", tone: "" },
    { icon: "share", title: "Instant Links", text: "Share password access via secure, expiring links.", tone: "!bg-secondary-container text-on-secondary-container" },
    { icon: "bolt", title: "Auto-Fill", text: "Seamless integration with your daily browsing.", tone: "!bg-tertiary-container text-on-tertiary-container" },
];
const about = ["Encrypted local-only storage", "Intelligent form auto-fill", "Zero-knowledge link sharing"];
const google = [
    { icon: "fingerprint", title: "Identity Verification", text: "We use Google OAuth solely to identify your account and anchor your encrypted vault." },
    { icon: "shield_lock", title: "Zero-Knowledge Sync", text: "Data is encrypted with your Master PIN locally. We never see your raw passwords." },
    { icon: "no_accounts", title: "Privacy First", text: "We do not access your files, emails, or contacts. Your data is yours alone." },
];
</script>

<style scoped>
/* Black in both themes, so the headline is the strongest thing on the page. */
.hero {
    display: grid;
    grid-template-columns: minmax(0, 1fr) 380px;
    gap: clamp(32px, 5vw, 96px);
    align-items: center;
    height: clamp(560px, 76vh, 780px);
    padding: 0 clamp(40px, 5vw, 88px);
    overflow: hidden;
    border-radius: 40px;
    background: #111;
    color: #fff;
}
.hero h1 { display: grid; align-items: end; min-height: 4.2em; margin-bottom: 40px; font-size: clamp(44px, 5.7vw, 92px); font-weight: 700; line-height: 1.04; letter-spacing: -.035em; }
.hero .btn { height: 58px; padding: 0 34px; border-radius: 29px; background: #fff; color: #111; font-size: 18px; }
.hero .btn:active { border-radius: 14px; }
.hero-popup { align-self: end; height: min(88%, 500px); border-radius: 28px 28px 0 0; }
.big { font-size: clamp(28px, 2.8vw, 42px); }
.phrase-enter-active, .phrase-leave-active { transition: opacity .4s, transform .5s cubic-bezier(.16, 1, .3, 1), filter .4s; }
.phrase-enter-from { opacity: 0; filter: blur(8px); transform: translateY(14px); }
.phrase-leave-to { opacity: 0; filter: blur(8px); transform: translateY(-14px); }
@media (max-width: 900px) {
    .hero { grid-template-columns: minmax(0, 1fr); gap: 0; justify-items: center; height: auto; padding: 0 24px; border-radius: 32px; }
    .hero h1 { font-size: clamp(38px, 11vw, 64px); }
    .hero-popup { height: 400px; }
}
@media (prefers-color-scheme: dark) {
    .hero { background: #1e1e1e; }
}
</style>
