<template>
    <div class="page">
        <PageHeader title="Manage access">Remove anyone who no longer needs this login.</PageHeader>

        <div v-if="isLoading" class="card !p-10 grid justify-items-center text-center">
            <ShapeLoader label="Connecting to Privé" />
            <p class="mt-6 text-on-surface-variant">Connecting to the Privé extension…</p>
        </div>

        <div v-else-if="errorMessage" class="card !p-10 grid justify-items-center text-center" role="alert">
            <span class="avatar !w-14 !h-14 !bg-error-container !text-on-error-container"><span class="icon !text-[28px]">error</span></span>
            <h2 class="section-title mt-5">Something went wrong</h2>
            <p class="mt-1 text-on-surface-variant whitespace-pre-line">{{ errorMessage }}</p>
            <button class="btn btn-filled mt-6" @click="retry">Try again</button>
        </div>

        <div v-else>
            <div class="flex items-center gap-4 p-5 rounded-[24px] bg-secondary-container text-on-secondary-container">
                <span class="avatar">
                    <img v-if="shareDetails?.logo" :src="shareDetails.logo" alt="" class="w-5 h-5 object-contain" @load="handleImageLoad" @error="handleImageError" />
                    <span v-else>{{ shareDetails?.site?.charAt(0)?.toUpperCase() || '?' }}</span>
                </span>
                <div class="min-w-0">
                    <h2 class="font-semibold truncate">{{ shareDetails?.site }}</h2>
                    <p class="text-[15px] truncate">{{ shareDetails?.username }}</p>
                </div>
            </div>

            <h3 class="mt-5 mb-1.5 mx-1 text-[15px] font-semibold text-primary">
                {{ users.length === 1 ? "1 person has access" : `${users.length} people have access` }}
            </h3>
            <p v-if="users.length === 0" class="card text-center text-on-surface-variant">No one has opened this link yet.</p>
            <TransitionGroup v-else name="user-list" tag="ul" class="group-list">
                <li v-for="user in users" :key="user.id" class="flex items-center gap-3 px-3 py-2 min-h-[56px]">
                    <span class="avatar">
                        <img v-if="user.avatar" :src="user.avatar" alt="" class="w-full h-full object-cover" />
                        <span v-else class="uppercase">{{ user.first_name?.[0] || user.email?.[0] || 'U' }}</span>
                    </span>
                    <span class="flex-1 min-w-0">
                        <strong class="block font-semibold truncate">{{ user.first_name ? `${user.first_name} ${user.last_name || ''}`.trim() : (user.email || 'Unknown user') }}</strong>
                        <span v-if="user.email" class="block text-[15px] text-on-surface-variant truncate">{{ user.email }}</span>
                    </span>
                    <button class="icon-btn" title="Remove access" :aria-label="`Remove access for ${user.first_name || user.email || 'this person'}`" @click="removeUser(user.id)">
                        <span class="icon">close</span>
                    </button>
                </li>
            </TransitionGroup>
        </div>

        <router-link to="/" class="btn btn-tonal mt-6"><span class="icon !text-[18px]">arrow_back</span>Back to home</router-link>

        <PinModal
            v-model:isOpen="isPinModalOpen"
            ref="pinModalRef"
            title="Remove this person?"
            message="They’ll lose access to this login. Enter your Master PIN to confirm."
            @confirm="handlePinConfirm"
        />
    </div>
</template>

<script setup>
import { ref, onMounted } from "vue";
import { useHead } from "@unhead/vue";
import PageHeader from "../components/PageHeader.vue";
import ShapeLoader from "../components/ShapeLoader.vue";
import PinModal from "../components/PinModal.vue";
import { toast } from 'vue-sonner';

useHead({
    title: "Manage Access",
    meta: [
        {
            name: "description",
            content: "Manage and revoke access to your shared Privé credentials.",
        },
    ],
});

const shareId = ref(new URLSearchParams(window.location.search).get("share_id"));

const isLoading = ref(true);
const errorMessage = ref("");
const shareDetails = ref(null);
const users = ref([]);

const handleImageLoad = (e) => {
    if (shareDetails.value?.logo?.includes("faviconV2") && e.target.naturalWidth <= 16) {
        shareDetails.value.logo = "/prive.svg";
    }
};

const handleImageError = () => {
    if (shareDetails.value?.logo && !shareDetails.value.logo.includes("faviconV2")) {
        shareDetails.value.logo = `https://t3.gstatic.com/faviconV2?client=SOCIAL&type=FAVICON&fallback_opts=TYPE,SIZE,URL&url=http://${shareDetails.value?.site}&size=128`;
    } else if (shareDetails.value) {
        shareDetails.value.logo = "/prive.svg";
    }
};

// Modal State
const isPinModalOpen = ref(false);
const pendingUserId = ref(null);
const pinModalRef = ref(null);

// Get the extension ID from the URL parameter (passed by popup.js)
const extensionId = ref(new URLSearchParams(window.location.search).get("ext_id"));

/**
 * Sends a message directly to the extension via chrome.runtime.sendMessage (externally_connectable)
 * Falls back to the window.postMessage content script bridge if chrome.runtime is unavailable.
 */
function sendToExtension(message) {
    return new Promise((resolve, reject) => {
        // Method 1: Direct chrome.runtime.sendMessage (externally_connectable)
        if (extensionId.value && typeof chrome !== "undefined" && chrome.runtime && chrome.runtime.sendMessage) {
            try {
                chrome.runtime.sendMessage(extensionId.value, message, (response) => {
                    if (chrome.runtime.lastError) {
                        console.warn("[ManageAccess] Direct message failed:", chrome.runtime.lastError.message);
                        // Fall back to content script bridge
                        sendViaContentScript(message).then(resolve).catch(reject);
                    } else {
                        console.log("[ManageAccess] ✅ Direct response:", response);
                        resolve(response);
                    }
                });
                return;
            } catch (e) {
                console.warn("[ManageAccess] chrome.runtime.sendMessage threw:", e);
            }
        }
        
        // Method 2: Content script bridge (fallback)
        sendViaContentScript(message).then(resolve).catch(reject);
    });
}

function sendViaContentScript(message) {
    return new Promise((resolve, reject) => {
        const responseType = `${message.type}_RESPONSE`;
        
        let resolved = false;
        const handler = (event) => {
            if (event.data && event.data.source === "prive-extension" && event.data.type === responseType) {
                resolved = true;
                window.removeEventListener("message", handler);
                resolve(event.data);
            }
        };
        window.addEventListener("message", handler);
        
        const payloadObj = {
            source: "prive-web",
            type: message.type,
            payload: message,
        };

        // Send immediately
        window.postMessage(payloadObj, "*");
        
        // Retry every 500ms in case content script isn't loaded yet
        let attempts = 0;
        const interval = setInterval(() => {
            if (resolved) {
                clearInterval(interval);
                return;
            }
            window.postMessage(payloadObj, "*");
            attempts++;
            if (attempts >= 10) { // 5 seconds timeout
                clearInterval(interval);
                if (!resolved) {
                    window.removeEventListener("message", handler);
                    reject(new Error("Content script bridge timeout"));
                }
            }
        }, 500);
    });
}

async function fetchShareUsers() {
    isLoading.value = true;
    errorMessage.value = "";
    
    try {
        const response = await sendToExtension({
            type: "GET_SHARE_USERS",
            id: shareId.value,
        });
        
        isLoading.value = false;
        
        if (response && response.success) {
            shareDetails.value = response.data.share;
            users.value = response.data.users || [];
        } else {
            errorMessage.value = response?.error || "Failed to load share details.";
        }
    } catch (err) {
        isLoading.value = false;
        errorMessage.value = `Could not connect to the Privé extension.\n\nMake sure:\n• The extension is installed and enabled\n• You reloaded the extension after the update\n• Open this page from the extension popup`;
        console.error("[ManageAccess] Error:", err);
    }
}

const removeUser = (userId) => {
    pendingUserId.value = userId;
    isPinModalOpen.value = true;
};

const handlePinConfirm = async (pin) => {
    if (pin.length < 4) {
        pinModalRef.value?.showError("Enter all four digits.");
        return;
    }

    try {
        // Step 1: Verify PIN
        const unlockRes = await sendToExtension({
            type: "UNLOCK_VAULT",
            password: pin,
        });

        if (!unlockRes || !unlockRes.success) {
            const reason = unlockRes?.error;
            pinModalRef.value?.showError(!reason || reason === "Incorrect PIN" ? undefined : reason);
            return;
        }

        // Step 2: Remove User
        const response = await sendToExtension({
            type: "REMOVE_SHARE_USER",
            shareId: shareId.value,
            userId: pendingUserId.value,
        });
        
        if (response && response.success) {
            pinModalRef.value?.showSuccess();
            setTimeout(() => {
                isPinModalOpen.value = false;
                users.value = users.value.filter(u => u.id !== pendingUserId.value);
                toast.success("Access removed");
                pendingUserId.value = null;
            }, 400);
        } else {
            pinModalRef.value?.showError(response?.error || "Could not remove this person.");
        }
    } catch (err) {
        pinModalRef.value?.showError("Privé isn’t responding. Try again.");
    }
};

const retry = () => {
    fetchShareUsers();
};

onMounted(() => {
    if (!shareId.value) {
        isLoading.value = false;
        errorMessage.value = "No share ID found in the URL.";
        return;
    }

    console.log("[ManageAccess] 🚀 Mounted | share_id:", shareId.value, "| ext_id:", extensionId.value);
    fetchShareUsers();
});
</script>

<style scoped>
.user-list-enter-active {
    transition: all 0.35s ease;
}
.user-list-leave-active {
    transition: all 0.25s ease;
}
.user-list-enter-from {
    opacity: 0;
    transform: translateX(-12px);
}
.user-list-leave-to {
    opacity: 0;
    transform: translateX(12px);
}
</style>
