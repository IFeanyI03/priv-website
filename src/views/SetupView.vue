<template>
    <div>
        <div class="page">
        <PageHeader title="Set up permissions">Give Privé the browser permissions it needs.</PageHeader>

        <div class="space-y-16">
            <!-- Step 1 -->
            <section class="relative pl-12 border-l-2 border-outline-variant">
                <div
                    class="absolute -left-4 top-0 w-8 h-8 rounded-full bg-primary text-on-primary flex items-center justify-center font-bold text-sm"
                >
                    1
                </div>
                <h2 class="text-2xl font-bold tracking-tight mb-3 text-on-surface">Open Browser Settings</h2>
                <p class="text-on-surface-variant mb-4 leading-relaxed text-base">
                    Copy and paste the link below into your browser's URL bar to
                    open the site settings directly.
                </p>
                <div
                    class="bg-surface-container p-4 rounded-2xl flex items-center justify-between gap-3 overflow-x-auto"
                >
                    <span class="font-monospace text-sm md:text-base text-on-surface-variant select-all truncate">
                        {{ settingsUrl }}
                    </span>
                    <button
                        @click="copyUrl"
                        class="btn btn-tonal !h-9 !px-4"
                    >
                        <span class="icon !text-[17px]">{{ copied ? 'done' : 'content_copy' }}</span>
                        <span>{{ copied ? 'Copied' : 'Copy' }}</span>
                    </button>
                </div>
            </section>

            <!-- Step 2 -->
            <section class="relative pl-12 border-l-2 border-outline-variant">
                <div
                    class="absolute -left-4 top-0 w-8 h-8 rounded-full bg-secondary-container text-on-secondary-container flex items-center justify-center font-bold text-sm"
                >
                    2
                </div>
                <h2 class="text-2xl font-bold tracking-tight mb-3 text-on-surface">Privacy and Security</h2>
                <p class="text-on-surface-variant leading-relaxed text-base">
                    Navigate to the <strong class="text-on-surface">Privacy and security</strong> tab on
                    the left sidebar and select
                    <strong class="text-on-surface">Site settings</strong> at the bottom of the list.
                </p>
            </section>

            <!-- Step 3 -->
            <section class="relative pl-12 border-l-2 border-outline-variant">
                <div
                    class="absolute -left-4 top-0 w-8 h-8 rounded-full bg-secondary-container text-on-secondary-container flex items-center justify-center font-bold text-sm"
                >
                    3
                </div>
                <h2 class="text-2xl font-bold tracking-tight mb-3 text-on-surface">Select Privé Domain</h2>
                <p class="text-on-surface-variant leading-relaxed text-base">
                    Under "Recent activity," click on
                    <strong class="text-on-surface">prive-extension.com</strong> to enter the
                    specific permission settings for the vault.
                </p>
            </section>

            <!-- Step 4 -->
            <section class="relative pl-12 border-l-2 border-outline-variant">
                <div
                    class="absolute -left-4 top-0 w-8 h-8 rounded-full bg-secondary-container text-on-secondary-container flex items-center justify-center font-bold text-sm"
                >
                    4
                </div>
                <h2 class="text-2xl font-bold tracking-tight mb-3 text-on-surface">
                    Enable Local Network Access
                </h2>
                <p class="text-on-surface-variant leading-relaxed mb-6 text-base">
                    Scroll to the bottom of the permissions list. Find
                    <strong class="text-on-surface">Local network access</strong> and set it to
                    <span class="text-on-surface font-bold">Allow</span>.
                </p>
                <div
                    class="bg-surface-container p-6 rounded-[24px] flex items-center gap-4 text-left"
                >
                    <span class="icon text-3xl text-on-surface-variant"
                        >verified_user</span
                    >
                    <p class="text-xs md:text-base text-on-surface-variant leading-relaxed">
                        This allows the extension to communicate securely with
                        your local encrypted vault on your device.
                    </p>
                </div>
            </section>

            <!-- Step 5 -->
            <section class="relative pl-12">
                <div
                    class="absolute -left-4 top-0 w-8 h-8 rounded-full bg-secondary-container text-on-secondary-container flex items-center justify-center font-bold text-sm"
                >
                    5
                </div>
                <h2 class="text-2xl font-bold tracking-tight mb-3 text-on-surface">Restart and Sync</h2>
                <p class="text-on-surface-variant leading-relaxed text-base">
                    Finally,
                    <span class="text-on-surface font-bold"
                        >restart your browser</span
                    >
                    to apply the new security settings and begin using the
                    extension with full protection.
                </p>
            </section>
        </div>
        </div>
    </div>
</template>

<script setup>
import PageHeader from "../components/PageHeader.vue";
import { ref } from "vue";
import { useHead } from "@unhead/vue";
import { toast } from "vue-sonner";

useHead({
    title: "Authorization Guide",
    meta: [
        {
            name: "description",
            content: "Step-by-step authorization guide for configuring Privé password manager extension permissions.",
        },
    ],
});

const settingsUrl = ref("chrome://settings/content/siteDetails?site=https://prive-extension.com");
const copied = ref(false);

const copyUrl = async () => {
    try {
        await navigator.clipboard.writeText(settingsUrl.value);
        copied.value = true;
        toast.success("Settings URL copied to clipboard");
        setTimeout(() => {
            copied.value = false;
        }, 2000);
    } catch {
        toast.error("Failed to copy URL");
    }
};
</script>

<style scoped>
.font-monospace {
    font-family:
        ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
}
</style>
