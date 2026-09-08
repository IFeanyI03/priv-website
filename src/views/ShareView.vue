<template>
    <BackgroundGridBeam
        className="min-h-screen flex flex-col items-center justify-start px-4 pt-28 md:pt-36 pb-20 w-full"
    >
        <div
            class="max-w-md mx-auto w-full text-center relative z-20 animate-fade-in"
        >
            <!-- Hero Header -->
            <section class="text-center mb-10">
                <div class="w-16 h-16 rounded-3xl bg-white/[0.03] border border-white/10 flex items-center justify-center mx-auto mb-6 text-white/50">
                    <span class="material-symbols-outlined text-3xl">share</span>
                </div>
                <h1 class="display-title text-4xl md:text-5xl font-extrabold tracking-tight mb-4 text-white">
                    Secure Share
                </h1>
                <p class="text-white/50 text-base md:text-lg max-w-sm mx-auto leading-relaxed">
                    Zero-knowledge link access. Securely connect your Privé extension to receive this credential.
                </p>
            </section>

            <!-- Loading State with Beam Spinner: Clean, floating, no background card or boxy border -->
            <div
                v-if="!errorMessage && !successMessage"
                class="flex flex-col items-center justify-center py-12 gap-5 text-center"
            >
                <BeamSpinner icon="lock" size="md" />
                <div class="flex flex-col gap-2 text-center">
                    <h2 class="text-xl md:text-2xl font-bold text-white tracking-tight">
                        Unlocking secure access...
                    </h2>
                    <p class="text-white/50 text-sm leading-relaxed">
                        Please wait while Privé securely routes your credential.
                    </p>
                </div>
            </div>

            <!-- Result Card: Red alert box on error, or apple-glass-card on success -->
            <div
                v-else
                :class="[
                    'rounded-[32px] p-8 md:p-10 space-y-6 transition-all duration-300',
                    errorMessage
                        ? 'bg-red-500/10 border border-red-500/25 backdrop-blur-xl shadow-[0_20px_40px_-15px_rgba(239,68,68,0.2)]'
                        : 'apple-glass-card'
                ]"
            >
                <!-- Success State Icon -->
                <div v-if="successMessage" class="flex justify-center py-2">
                    <div class="w-14 h-14 rounded-full border border-white/20 bg-white/10 flex items-center justify-center text-white shadow-[0_0_24px_rgba(255,255,255,0.2)]">
                        <span class="material-symbols-outlined text-3xl">check</span>
                    </div>
                </div>

                <!-- Error State Icon -->
                <div v-else-if="errorMessage" class="flex justify-center py-2">
                    <div class="w-14 h-14 rounded-full border border-red-500/30 bg-red-500/10 flex items-center justify-center text-red-400 shadow-[0_0_24px_rgba(239,68,68,0.2)]">
                        <span class="material-symbols-outlined text-3xl">gpp_maybe</span>
                    </div>
                </div>

                <div class="flex flex-col gap-2 text-center">
                    <h2 class="text-xl md:text-2xl font-bold text-white tracking-tight">
                        {{ successMessage ? "Secure Connection Established" : "Access Denied" }}
                    </h2>
                    <p class="text-white/50 text-sm leading-relaxed">
                        {{ successMessage ? successMessageText : errorMessage }}
                    </p>
                </div>
            </div>

            <!-- Single Bottom Back to Home button matching Delete Account -->
            <div class="text-center pt-8">
                <router-link
                    to="/"
                    class="apple-button inline-flex items-center gap-2 px-8 py-3.5 text-white font-semibold text-base rounded-full border border-white/20 bg-white/[0.06] hover:bg-white/[0.12] hover:border-white/35 shadow-[inset_0_1px_0_rgba(255,255,255,0.22),0_12px_32px_-8px_rgba(0,0,0,0.8)] backdrop-blur-xl"
                >
                    <span class="material-symbols-outlined text-sm">arrow_back</span>
                    <span>Back to Home</span>
                </router-link>
            </div>
        </div>
    </BackgroundGridBeam>
</template>

<script setup>
import { ref, onMounted, onUnmounted } from "vue";
import { useHead } from "@unhead/vue";
import { toast } from "vue-sonner";
import BackgroundGridBeam from "../components/BackgroundGridBeam.vue";
import BeamSpinner from "../components/BeamSpinner.vue";

useHead({
    title: "Secure Share Access",
    meta: [
        {
            name: "description",
            content: "Securely unlock and save credentials shared with you via Privé.",
        },
    ],
});

const errorMessage = ref("");
const successMessage = ref("");
const successMessageText = ref(
    "You can now safely view this in your Privé extension.",
);
let extensionTimeout = null;
let pollInterval = null;
let hasExtensionResponded = false;

const handleExtensionResponse = (event) => {
    if (event.data && event.data.source === "prive-extension") {
        hasExtensionResponded = true;

        if (pollInterval) clearInterval(pollInterval);
        if (extensionTimeout) clearTimeout(extensionTimeout);

        if (event.data.success) {
            if (event.data.type === "SAVE_COMPLETE") {
                successMessage.value = "Credential successfully saved to your Vault.";
                successMessageText.value = "The share access is now secure in your personal extension.";
                toast.success("Credential successfully saved to your Vault.");
                
                // Clear the hash from the URL so users don't see the IDs after it's saved
                window.history.replaceState(
                    null,
                    "",
                    window.location.pathname + window.location.search,
                );
            } else {
                successMessage.value = "Link decrypted.";
                successMessageText.value = "Please confirm the save in your browser extension modal.";
                toast.success("Link decrypted.");
            }
            errorMessage.value = "";
        } else {
            if (event.data.locked) {
                errorMessage.value = "Vault locked. Please click the Privé extension icon and enter your PIN to continue.";
                toast.error("Vault locked", { description: "Please enter your PIN in the extension." });
            } else {
                errorMessage.value = event.data.error || "Failed to unlock the link.";
                toast.error(errorMessage.value);
            }
            successMessage.value = "";
        }
    }
};

onMounted(() => {
    const hashString = window.location.hash.substring(1);
    const urlParams = new URLSearchParams(hashString);
    const shareId = urlParams.get("share_id");
    const key = urlParams.get("key");

    if (!shareId || !key) {
        errorMessage.value =
            "Invalid secure link. Please make sure you copied the entire URL.";
        return;
    }

    window.addEventListener("message", handleExtensionResponse);

    pollInterval = setInterval(() => {
        window.postMessage(
            {
                source: "prive-web",
                type: "RESOLVE_SHARE",
                payload: { shareId, key },
            },
            "*",
        );
    }, 500);

    // Increased timeout for better detection
    extensionTimeout = setTimeout(() => {
        if (!hasExtensionResponded) {
            clearInterval(pollInterval);
            errorMessage.value =
                "The Privé extension was not detected. Please install and pin the extension to decrypt this link.";
        }
    }, 10000);
});

onUnmounted(() => {
    window.removeEventListener("message", handleExtensionResponse);
    if (extensionTimeout) clearTimeout(extensionTimeout);
    if (pollInterval) clearInterval(pollInterval);
});
</script>
