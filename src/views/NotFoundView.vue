<template>
    <div class="max-w-xl mx-auto px-6 py-20 grid justify-items-center text-center">
        <div class="shape" :style="{ clipPath: shape }"><span class="icon !text-[30px]">search</span></div>
        <h1 class="page-title mt-6">Page not found</h1>
        <p class="mt-2 mb-7 text-on-surface-variant">This page doesn’t exist, or it has moved.</p>
        <router-link to="/" class="btn btn-filled">Back to home</router-link>
    </div>
</template>

<script setup>
import { useHead } from "@unhead/vue";
import { iconShape } from "../utils/shapes.js";

useHead({
    title: "Page Not Found",
});

const shape = iconShape();
</script>

<style scoped>
.shape { display: grid; place-items: center; width: 84px; height: 84px; background: var(--primary-container); color: var(--on-primary-container); }
</style>
