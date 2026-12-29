<template>
    <header class="mb-8">
        <h1 class="page-title">{{ title }}</h1>
        <p v-if="$slots.default" class="mt-4 text-xl text-on-surface-variant"><slot /></p>
    </header>
</template>

<script setup>
defineProps({
    title: { type: String, required: true },
});
</script>
