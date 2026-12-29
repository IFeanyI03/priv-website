<template>
    <div ref="shape" class="shape-loader" role="status" :aria-label="label"></div>
</template>

<script setup>
import { onMounted, onUnmounted, ref } from "vue";
import { morph } from "../utils/shapes.js";

defineProps({
    label: { type: String, default: "Loading" },
});

const shape = ref(null);
let stop;
onMounted(() => { stop = morph(shape.value); });
onUnmounted(() => stop?.());
</script>

<style scoped>
.shape-loader {
    width: 52px;
    height: 52px;
    background: var(--primary);
    transition: clip-path var(--slow), rotate var(--slow);
}
</style>
