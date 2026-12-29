<template>
    <div>
        <div class="page">
            <PageHeader title="Delete your account">This is permanent. Please read this page first.</PageHeader>

            <!-- Warning card (red marks only) -->
            <section
                class="bg-surface-container rounded-[24px] p-7 md:p-8 mb-12"
            >
                <div class="flex items-start gap-4">
                    <span class="icon flex-shrink-0 !text-[30px] text-error mt-0.5"
                        >warning</span
                    >
                    <div>
                        <h2 class="text-2xl font-bold tracking-tight mb-4">
                            What gets permanently deleted
                        </h2>
                        <ul class="space-y-2.5 text-base md:text-lg">
                            <li class="flex items-start gap-2.5">
                                <span class="font-bold text-error mt-0.5">✕</span>
                                <span>Your Privé account and login credentials</span>
                            </li>
                            <li class="flex items-start gap-2.5">
                                <span class="font-bold text-error mt-0.5">✕</span>
                                <span v-html="formatPhrase('All saved passwords stored in your encrypted vault')"></span>
                            </li>
                            <li class="flex items-start gap-2.5">
                                <span class="font-bold text-error mt-0.5">✕</span>
                                <span>All active shared links you have created</span>
                            </li>
                            <li class="flex items-start gap-2.5">
                                <span class="font-bold text-error mt-0.5">✕</span>
                                <span>Any shared credentials others granted you access to</span>
                            </li>
                        </ul>
                        <p class="mt-5 text-base font-medium">
                            This action <strong>cannot</strong> be undone. There is no recovery option.
                        </p>
                    </div>
                </div>
            </section>

            <!-- Steps -->
            <section class="mb-14">
                <h2 class="text-2xl font-bold tracking-tight mb-3 text-on-surface">
                    How to delete your account
                </h2>
                <p class="text-on-surface-variant mb-6 text-base md:text-lg">
                    Delete your account in the Privé browser extension. You’ll need
                    your Master PIN or a passkey you’ve already set up in Privé.
                </p>

                <div class="space-y-4">
                    <div
                        v-for="(step, i) in steps"
                        :key="i"
                        class="bg-surface-container flex items-start gap-5 p-6 rounded-[24px]"
                    >
                        <div
                            class="avatar"
                        >
                            {{ i + 1 }}
                        </div>
                        <div class="flex-1">
                            <div class="font-semibold text-on-surface mb-1">
                                {{ step.title }}
                            </div>
                            <div class="text-on-surface-variant text-base leading-relaxed">
                                {{ step.desc }}
                            </div>
                        </div>
                        <span
                            class="icon text-on-surface-variant flex-shrink-0 ml-auto hidden md:block text-2xl"
                            >{{ step.icon }}</span
                        >
                    </div>
                </div>
            </section>

            <!-- FAQ -->
            <section class="mb-14">
                <h2 class="text-2xl font-bold tracking-tight mb-6 text-on-surface">
                    Questions
                </h2>
                <div class="space-y-4">
                    <div
                        v-for="faq in faqs"
                        :key="faq.q"
                        class="bg-surface-container p-6 rounded-[24px]"
                    >
                        <h3 class="font-semibold text-on-surface mb-2 text-base" v-html="formatPhrase(faq.q)"></h3>
                        <p class="text-on-surface-variant text-base leading-relaxed">{{ faq.a }}</p>
                    </div>
                </div>
            </section>

            <!-- CTA -->
            <section class="text-center pt-4">
                <p class="text-on-surface-variant text-base mb-4">
                    Changed your mind? Your data is safe — no action needed.
                </p>
                <router-link
                    to="/"
                    class="btn btn-tonal"
                >
                    <span class="icon !text-[18px]">arrow_back</span>
                    <span>Back to home</span>
                </router-link>
            </section>
        </div>
    </div>
</template>

<script setup>
import PageHeader from "../components/PageHeader.vue";
import { useHead } from "@unhead/vue";
import { formatPhrase } from "../utils/formatPhrase.js";

useHead({
    title: "Delete Account",
    meta: [
        {
            name: "description",
            content: "Learn how to permanently delete your Privé account and vault data securely.",
        },
    ],
});

const steps = [
    {
        title: "Open the Privé extension",
        desc: "Click the Privé icon in your browser toolbar. If your vault is locked, use your Master PIN or an enabled passkey to unlock it.",
        icon: "extension",
    },
    {
        title: "Go to Settings",
        desc: "Tap Settings in the bar at the top of the extension.",
        icon: "settings",
    },
    {
        title: "Open Account settings",
        desc: "Tap the Account row to open your account details page.",
        icon: "manage_accounts",
    },
    {
        title: "Tap Delete account",
        desc: "You’ll find it in red at the bottom of the Account page.",
        icon: "delete_forever",
    },
    {
        title: "Verify your identity and confirm deletion",
        desc: "If biometric unlock is enabled, Privé prompts you to use your passkey. After verification, choose Delete. You can also use your four-digit Master PIN. Entering the correct PIN completes deletion immediately.",
        icon: "lock",
    },
];

const faqs = [
    {
        q: "Can I recover my account after deletion?",
        a: "No. Deletion is immediate and permanent. Because Privé uses zero-knowledge encryption, we have no access to your data and cannot restore it.",
    },
    {
        q: "What happens to people I shared passwords with?",
        a: "Any active shared links you created will be revoked. Recipients who already saved the credential to their own vault will retain access to their local copy.",
    },
    {
        q: "What if I forget my Master PIN before deleting?",
        a: "Your Master PIN cannot be reset. If you already enabled a passkey, you can use it in the same browser profile. Without either method, you cannot confirm deletion in the extension.",
    },
    {
        q: "Why is deletion done through the extension and not this website?",
        a: "Privé verifies your identity again in the extension before deleting your account. This website cannot perform that check.",
    },
];
</script>
