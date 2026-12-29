<script setup lang="ts">
import { Toaster } from 'vue-sonner'
import { useHead } from '@unhead/vue'
import { onMounted, onUnmounted, ref } from 'vue'

useHead({
  titleTemplate: (title) => title ? `${title} | Privé` : 'Privé | Security Made Simple',
  meta: [
    { name: 'description', content: 'A lightweight, privacy-first password manager. Encrypt your credentials locally with zero-knowledge architecture.' },
    { property: 'og:type', content: 'website' },
    { property: 'og:url', content: 'https://prive-extension.com/' },
    { property: 'og:title', content: 'Privé: Security Made Simple' },
    { property: 'og:description', content: 'Securely store and share credentials without the bloat. Built with local AES encryption.' },
    { property: 'og:image', content: 'https://res.cloudinary.com/dahlcyt3t/image/upload/q_auto/f_auto/v1776214452/web-screenshot_zkkl2g.png' },
    { name: 'twitter:card', content: 'summary_large_image' },
    { name: 'twitter:title', content: 'Privé | Privacy-First Password Management' },
    { name: 'twitter:description', content: 'Lightweight password management with one-click auto-fill and secure sharing.' },
    { name: 'twitter:image', content: 'https://res.cloudinary.com/dahlcyt3t/image/upload/q_auto/f_auto/v1776214452/web-screenshot_zkkl2g.png' }
  ],
  link: [
    { rel: 'canonical', href: 'https://prive-extension.com' }
  ]
})

// The bar shrinks while scrolling down and opens again on the way up.
const compact = ref(false)
const menuOpen = ref(false)
let last = 0
const onScroll = () => {
  const top = window.scrollY
  if (Math.abs(top - last) < 4 && top > 40) return
  compact.value = top > 40 && top > last
  if (compact.value) menuOpen.value = false
  last = top
}
const onKey = (e) => { if (e.key === 'Escape') menuOpen.value = false }
onMounted(() => {
  window.addEventListener('scroll', onScroll, { passive: true })
  window.addEventListener('keydown', onKey)
})
onUnmounted(() => {
  window.removeEventListener('scroll', onScroll)
  window.removeEventListener('keydown', onKey)
})

const dev = 'https://portfolio-ifeanyi03s.vercel.app/'
const store = 'https://chromewebstore.google.com/detail/ddfeinomekibmkeoekajdeconmeielfh'
</script>

<template>
    <div class="min-h-screen flex flex-col">
        <Toaster
            position="bottom-center"
            :toastOptions="{
                style: {
                    background: 'var(--inverse-surface)',
                    color: 'var(--inverse-on-surface)',
                    border: 0,
                    borderRadius: '14px',
                    fontFamily: 'inherit',
                    fontSize: '13px',
                    padding: '13px 16px'
                },
                classNames: { description: '!text-inherit opacity-80' }
            }"
        />
        <header :class="['bar', { compact }]" @focusin="compact = false">
            <router-link to="/" class="brand"><img src="/prive.svg" alt="" /><span>Privé</span></router-link>
            <nav>
                <router-link to="/how-to-use">How to use</router-link>
                <router-link to="/privacy">Privacy</router-link>
                <a :href="dev" target="_blank" rel="noopener">Meet the developer</a>
            </nav>
            <a :href="store" target="_blank" rel="noopener" class="btn btn-filled">Add to browser</a>
            <button class="menu-btn icon-btn" aria-label="Menu" aria-controls="menu" :aria-expanded="menuOpen" @click="menuOpen = !menuOpen">
                <span class="icon">{{ menuOpen ? "close" : "menu" }}</span>
            </button>
            <nav v-if="menuOpen" id="menu" class="menu" @click="menuOpen = false">
                <router-link to="/how-to-use">How to use</router-link>
                <router-link to="/privacy">Privacy</router-link>
                <a :href="dev" target="_blank" rel="noopener">Meet the developer</a>
            </nav>
        </header>

        <main class="flex-1 pt-28">
            <router-view v-slot="{ Component }">
                <transition name="page-fade" mode="out-in">
                    <component :is="Component" />
                </transition>
            </router-view>
        </main>

        <footer class="px-6 py-10 text-center text-base text-on-surface-variant">
            <nav class="flex flex-wrap justify-center gap-x-6 gap-y-2 font-semibold">
                <router-link to="/how-to-use" class="hover:underline underline-offset-4">How to use</router-link>
                <router-link to="/privacy" class="hover:underline underline-offset-4">Privacy policy</router-link>
                <router-link to="/delete-account" class="hover:underline underline-offset-4">Delete account</router-link>
            </nav>
            <p class="mt-3">&copy; 2026 Privé Extension</p>
        </footer>
    </div>
</template>

<style scoped>
.bar {
    position: fixed;
    top: 14px;
    left: 50%;
    width: max-content;
    max-width: calc(100vw - 24px);
    z-index: 50;
    display: flex;
    align-items: center;
    height: 64px;
    padding: 0 8px 0 22px;
    translate: -50%;
    border-radius: 32px;
    background: var(--surface-container-highest);
    box-shadow: var(--float);
    white-space: nowrap;
    transition: height var(--move), padding var(--move);
}
.brand { display: flex; align-items: center; gap: 10px; font-size: 20px; font-weight: 700; }
.brand img { width: 30px; height: 30px; transition: width var(--move); }
nav a { display: inline-block; }
.menu-btn { display: none; }
.bar nav:not(.menu) { margin-left: 12px; display: flex; max-width: 370px; overflow: hidden; transition: max-width var(--move), opacity .15s, visibility .3s; }
.bar nav a { padding: 8px 16px; border-radius: 20px; color: var(--on-surface-variant); font-size: 16px; font-weight: 600; }
.bar nav a:hover { background: color-mix(in srgb, var(--on-surface) 8%, transparent); }
.bar nav .router-link-active { color: var(--primary); }
.bar .btn { height: 48px; margin-left: 14px; padding: 0 24px; font-size: 16px; transition: height var(--move), padding var(--move), border-radius var(--spring); }
.compact { height: 52px; padding: 0 6px 0 16px; }
.compact .brand { font-size: 17px; }
.compact .brand img { width: 24px; }
.compact nav:not(.menu) { max-width: 0; margin-left: 0; opacity: 0; visibility: hidden; }
.compact .btn { height: 40px; padding: 0 16px; font-size: 14.5px; }
@media (max-width: 640px) {
    .bar nav:not(.menu) { display: none; }
    .bar:not(.compact) .menu-btn { display: grid; width: 44px; height: 44px; margin-left: 4px; }
    .bar .btn { padding: 0 18px; }
    .menu { position: absolute; top: calc(100% + 8px); right: 0; display: grid; min-width: 220px; padding: 8px; border-radius: 24px; background: var(--surface-container-highest); box-shadow: var(--float); }
    .bar .menu a { padding: 13px 16px; font-size: 17px; }
}
</style>

<style>
.page-fade-enter-active,
.page-fade-leave-active {
    transition: opacity .2s, transform .25s cubic-bezier(.16, 1, .3, 1);
}
.page-fade-enter-from { opacity: 0; transform: translateY(6px); }
.page-fade-leave-to { opacity: 0; }
</style>
