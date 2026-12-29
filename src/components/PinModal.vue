<template>
    <div v-if="isOpen" class="fixed inset-0 z-[100] flex items-center justify-center p-6 bg-black/45" @click.self="close" @keydown.esc="close">
        <div class="dialog" role="dialog" aria-modal="true" aria-labelledby="pin-title">
            <h2 id="pin-title" class="section-title">{{ title }}</h2>
            <p :class="['mt-2 text-base', error ? 'text-error font-semibold' : 'text-on-surface-variant']" role="status">{{ error || message }}</p>

            <div :class="['pins', { wrong: isError }]">
                <input
                    v-for="(digit, index) in pinLength"
                    :key="index"
                    ref="pinInputs"
                    v-model="pinValues[index]"
                    class="pin"
                    type="password"
                    maxlength="1"
                    inputmode="numeric"
                    autocomplete="off"
                    :aria-label="`PIN digit ${digit} of 4`"
                    :data-filled="!!pinValues[index]"
                    :style="{ clipPath: pinShapes[index] }"
                    @input="handleInput($event, index)"
                    @keydown="handleKeydown($event, index)"
                />
            </div>

            <button class="btn text-primary" @click="close">Cancel</button>
        </div>
    </div>
</template>

<script setup>
import { computed, ref, watch, nextTick } from 'vue';
import { circle, randomShape } from '../utils/shapes.js';

const props = defineProps({
    isOpen: Boolean,
    title: { type: String, default: 'Confirm it’s you' },
    message: { type: String, default: 'Enter your Master PIN to continue.' }
});

const emit = defineEmits(['update:isOpen', 'confirm']);

const pinLength = 4;
const pinValues = ref(Array(pinLength).fill(''));
const pinInputs = ref([]);
const picked = ref(Array(pinLength).fill(''));
// Each digit is a circle until typed, then a random shape.
const pinShapes = computed(() => pinValues.value.map((value, i) => (value && picked.value[i]) || circle));

const error = ref('');
const isError = ref(false);

const resetPin = () => {
    pinValues.value = Array(pinLength).fill('');
    isError.value = false;
    nextTick(() => pinInputs.value[0]?.focus());
};

watch(() => props.isOpen, (newVal) => {
    if (!newVal) return;
    error.value = '';
    resetPin();
});

const handleInput = (e, index) => {
    error.value = '';
    const value = e.target.value;

    // Only allow numbers
    if (!/^\d*$/.test(value)) {
        pinValues.value[index] = '';
        return;
    }
    if (value) picked.value[index] = randomShape(picked.value.filter((_, i) => i !== index && pinValues.value[i]));

    if (value && index < pinLength - 1) {
        pinInputs.value[index + 1].focus();
    } else if (value && index === pinLength - 1) {
        // Auto-submit on 4th digit — nextTick ensures v-model has committed
        nextTick(() => confirm());
    }
};

const handleKeydown = (e, index) => {
    if (e.key === 'Backspace' && !pinValues.value[index] && index > 0) {
        e.preventDefault();
        pinValues.value[index - 1] = '';
        pinInputs.value[index - 1].focus();
    } else if (e.key === 'Enter') {
        confirm();
    }
};

const close = () => {
    emit('update:isOpen', false);
};

const confirm = () => {
    emit('confirm', pinValues.value.join(''));
};

defineExpose({
    showError: (text = 'Incorrect PIN. Try again.') => {
        error.value = text;
        isError.value = true;
        setTimeout(resetPin, 700);
    },
    showSuccess: () => {}
});
</script>

<style scoped>
.dialog {
    width: 100%;
    max-width: 400px;
    padding: 34px 30px 20px;
    border-radius: 28px;
    background: var(--surface-container-high);
    text-align: center;
    animation: pop .28s cubic-bezier(.3, 1.3, .4, 1);
}
.pins { display: flex; justify-content: center; gap: 12px; margin: 20px 0 12px; }
.pin {
    width: 40px;
    height: 40px;
    padding: 0;
    scale: .6;
    outline: 0;
    border-radius: 50%;
    background: var(--surface-container-highest);
    box-shadow: inset 0 0 0 2.5px var(--outline);
    color: transparent;
    caret-color: transparent;
    cursor: pointer;
    transition: clip-path var(--spring), scale var(--spring), background .2s;
}
.pin:focus { box-shadow: inset 0 0 0 4px var(--primary); }
.pin[data-filled="true"] { scale: 1; border-radius: 0; background: var(--primary); box-shadow: none; }
.wrong { animation: shake .4s; }
.wrong .pin { background: var(--error); }
@keyframes pop { from { scale: .88; opacity: 0; } }
@keyframes shake { 20%, 60% { translate: -7px; } 40%, 80% { translate: 7px; } }
</style>
