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
                <filter
                    :id="`beam-glow-${uid}`"
                    x="-50%"
                    y="-50%"
                    width="200%"
                    height="200%"
                >
                    <feGaussianBlur stdDeviation="2.5" result="blur" />
                    <feComposite
                        in="SourceGraphic"
                        in2="blur"
                        operator="over"
                    />
                </filter>
                <linearGradient
                    :id="`beam-grad-${uid}`"
                    x1="0%"
                    y1="0%"
                    x2="100%"
                    y2="100%"
                >
                    <stop offset="0%" stop-color="#ffffff" stop-opacity="0" />
                    <stop offset="35%" stop-color="#52525b" stop-opacity="0.25" />
                    <stop offset="70%" stop-color="#a1a1aa" stop-opacity="0.6" />
                    <stop offset="95%" stop-color="#ffffff" stop-opacity="1" />
                    <stop offset="100%" stop-color="#ffffff" stop-opacity="0.8" />
                </linearGradient>
            </defs>

            <!-- Background stationary subtle ring track -->
            <circle
                cx="32"
                cy="32"
                r="25"
                stroke="rgba(255, 255, 255, 0.08)"
                stroke-width="2.5"
            />

            <!-- Glowing beam arc: rotates forward, glows, then reverses back -->
            <g class="beam-rotating-group">
                <circle
                    cx="32"
                    cy="32"
                    r="25"
                    :stroke="`url(#beam-grad-${uid})`"
                    stroke-width="3"
                    stroke-linecap="round"
                    stroke-dasharray="157"
                    stroke-dashoffset="65"
                    :filter="`url(#beam-glow-${uid})`"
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
    transform-origin: 32px 32px;
    animation: beam-sweep 2.8s cubic-bezier(0.4, 0, 0.2, 1) infinite;
}

@keyframes beam-sweep {
    0% {
        transform: rotate(0deg);
        filter: drop-shadow(0 0 3px rgba(255, 255, 255, 0.35));
    }
    45% {
        transform: rotate(290deg);
        filter: drop-shadow(0 0 10px rgba(255, 255, 255, 0.95)) drop-shadow(0 0 18px rgba(255, 255, 255, 0.6));
    }
    55% {
        transform: rotate(290deg);
        filter: drop-shadow(0 0 10px rgba(255, 255, 255, 0.95)) drop-shadow(0 0 18px rgba(255, 255, 255, 0.6));
    }
    100% {
        transform: rotate(0deg);
        filter: drop-shadow(0 0 3px rgba(255, 255, 255, 0.35));
    }
}
</style>
