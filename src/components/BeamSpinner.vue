<template>
    <div
        :class="['relative inline-flex items-center justify-center select-none', sizeClasses]"
    >
        <svg
            class="w-full h-full"
            viewBox="0 0 64 64"
            fill="none"
            xmlns="http://www.w3.org/2000/svg"
        >
            <defs>
                <linearGradient
                    :id="`beam-grad-${uid}`"
                    x1="0%"
                    y1="0%"
                    x2="100%"
                    y2="100%"
                >
                    <stop offset="0%" stop-color="#ffffff" stop-opacity="0" />
                    <stop offset="30%" stop-color="#52525b" stop-opacity="0.15" />
                    <stop offset="65%" stop-color="#a1a1aa" stop-opacity="0.5" />
                    <stop offset="90%" stop-color="#ffffff" stop-opacity="0.9" />
                    <stop offset="100%" stop-color="#ffffff" stop-opacity="1" />
                </linearGradient>
            </defs>

            <!-- Rotating beam group: pure vector layered bloom - zero raster filter bounding boxes -->
            <g class="beam-rotating-group">
                <!-- Layer 1: Wide soft aura bloom -->
                <circle
                    cx="32"
                    cy="32"
                    r="24"
                    :stroke="`url(#beam-grad-${uid})`"
                    stroke-width="7"
                    stroke-linecap="round"
                    stroke-dasharray="151"
                    stroke-dashoffset="60"
                    opacity="0.16"
                />

                <!-- Layer 2: Mid glow halo -->
                <circle
                    cx="32"
                    cy="32"
                    r="24"
                    :stroke="`url(#beam-grad-${uid})`"
                    stroke-width="4.5"
                    stroke-linecap="round"
                    stroke-dasharray="151"
                    stroke-dashoffset="60"
                    opacity="0.4"
                />

                <!-- Layer 3: Crisp core beam arc -->
                <circle
                    cx="32"
                    cy="32"
                    r="24"
                    :stroke="`url(#beam-grad-${uid})`"
                    stroke-width="2.5"
                    stroke-linecap="round"
                    stroke-dasharray="151"
                    stroke-dashoffset="60"
                    opacity="1"
                />
            </g>
        </svg>

        <!-- Center Icon or Slot -->
        <div
            v-if="icon || $slots.default"
            class="absolute inset-0 flex items-center justify-center pointer-events-none text-white/80"
        >
            <slot>
                <span class="material-symbols-outlined text-2xl text-white/80">{{ icon }}</span>
            </slot>
        </div>
    </div>
</template>

<script setup>
import { useId, computed } from "vue";

const props = defineProps({
    icon: {
        type: String,
        default: "",
    },
    size: {
        type: String,
        default: "md", // sm, md, lg
    },
});

const uid = useId();

const sizeClasses = computed(() => {
    switch (props.size) {
        case "sm":
            return "w-10 h-10";
        case "lg":
            return "w-20 h-20";
        case "md":
        default:
            return "w-16 h-16";
    }
});
</script>

<style scoped>
.beam-rotating-group {
    transform-box: view-box;
    transform-origin: 32px 32px;
    animation: beam-sweep 2.8s cubic-bezier(0.4, 0, 0.2, 1) infinite;
}

@keyframes beam-sweep {
    0% {
        transform: rotate(0deg);
        opacity: 0.75;
    }
    45% {
        transform: rotate(290deg);
        opacity: 1;
    }
    55% {
        transform: rotate(290deg);
        opacity: 1;
    }
    100% {
        transform: rotate(0deg);
        opacity: 0.75;
    }
}
</style>
