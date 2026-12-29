<template>
    <div class="page">
        <PageHeader title="Someone shared a login">Privé will add it to your vault.</PageHeader>

        <div class="card !p-10 grid justify-items-center text-center" aria-live="polite">
            <template v-if="!errorMessage && !successMessage">
                <ShapeLoader label="Opening the link" />
                <h2 class="section-title mt-6">Opening the link…</h2>
                <p class="mt-1 text-on-surface-variant">Keep this page open while Privé gets the login.</p>
            </template>
            <template v-else>
                <span :class="['avatar !w-14 !h-14', errorMessage && '!bg-error-container !text-on-error-container']">
                    <span class="icon !text-[28px]">{{ errorMessage ? "error" : "check" }}</span>
                </span>
                <h2 class="section-title mt-5">{{ successMessage || "Couldn’t open this link" }}</h2>
                <p class="mt-1 max-w-[30em] text-on-surface-variant">{{ successMessage ? successMessageText : errorMessage }}</p>
            </template>
        </div>

        <router-link to="/" class="btn btn-tonal mt-6"><span class="icon !text-[18px]">arrow_back</span>Back to home</router-link>
    </div>
</template>

<script setup>
import { ref, onMounted, onUnmounted } from "vue";
import { useHead } from "@unhead/vue";
import { toast } from "vue-sonner";
import PageHeader from "../components/PageHeader.vue";
import ShapeLoader from "../components/ShapeLoader.vue";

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
