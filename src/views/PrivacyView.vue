<template>
    <div>
        <div class="page">
        <PageHeader title="Privacy policy">Effective Date: December 2026</PageHeader>

        <div class="space-y-12">
            <section>
                <h2
                    class="text-2xl font-bold tracking-tight text-on-surface mb-4 flex items-center gap-2"
                >
                    <span class="text-on-surface-variant text-3xl">1.</span> Data
                    Collection & Use
                </h2>
                <p class="text-on-surface-variant leading-relaxed">
                    Privé collects the minimum data necessary to provide its
                    core functionality. We store your encrypted passwords and
                    vault data. This data is synced to our secure backend but is
                    strictly encrypted on your device using your Master PIN
                    before transmission. We cannot see, read, or access your
                    passwords or decryption keys.
                </p>
            </section>

            <section>
                <h2
                    class="text-2xl font-bold tracking-tight text-on-surface mb-4 flex items-center gap-2"
                >
                    <span class="text-on-surface-variant text-3xl">2.</span> Data Sharing
                    & Third Parties
                </h2>
                <p class="text-on-surface-variant leading-relaxed">
                    <strong>No Sale of Data:</strong> We do not sell, rent, or
                    trade your personal data to any third parties.<br /><br />
                    <strong>Third-Party Services:</strong> We share account data only
                    with <strong>Google</strong> (via the Chrome Identity API)
                    solely for the purpose of authenticating your identity
                    (OAuth) and synchronizing your encrypted vault across your
                    devices.<br /><br />
                    <strong>Ads & Cookies:</strong> The Home, How to Use and
                    Privacy pages of this website load Google AdSense. Google
                    and its partners may use cookies and similar technology,
                    and receive details such as your IP address and browser
                    type, to show and measure ads, including ads based on your
                    visits to this and other websites. You can turn off
                    personalised ads in
                    <a
                        href="https://myadcenter.google.com/"
                        target="_blank"
                        rel="noopener"
                        class="underline"
                        >Google’s My Ad Center</a
                    >
                    and read
                    <a
                        href="https://policies.google.com/technologies/partner-sites"
                        target="_blank"
                        rel="noopener"
                        class="underline"
                        >how Google uses this data</a
                    >. We don’t load AdSense on pages where you enter your PIN,
                    open shared logins or manage your account, and we never give
                    advertisers your vault data.
                </p>
            </section>

            <section>
                <h2
                    class="text-2xl font-bold tracking-tight text-on-surface mb-6 flex items-center gap-2"
                >
                    <span class="text-on-surface-variant text-3xl">3.</span> Chrome
                    Permissions & Browser Alerts
                </h2>
                <p class="text-on-surface-variant leading-relaxed mb-6">
                    To provide seamless password management and zero-knowledge encryption, 
                    Privé requires specific Chrome permissions. When installing or updating 
                    the extension from the Chrome Web Store, Chrome displays an installation 
                    dialogue with permission alerts. We adhere strictly to the Chrome Web Store 
                    User Data Policy, including the Limited Use requirements.
                </p>

                <!-- Chrome Alert Notice Box -->
                <div
                    class="p-6 rounded-[24px] bg-surface mb-8"
                >
                    <div class="flex items-start gap-3">
                        <span class="icon text-on-surface-variant mt-0.5">info</span>
                        <div>
                            <h3 class="text-on-surface font-semibold text-lg mb-1">
                                Understanding Chrome's Permission Alerts
                            </h3>
                            <p class="text-on-surface-variant text-base leading-relaxed">
                                Standard browser alerts can sometimes sound broader than they actually are. 
                                Below is a transparent breakdown of the exact permissions Privé requests, 
                                the corresponding browser alerts triggered, and why each is strictly required.
                            </p>
                        </div>
                    </div>
                </div>

                <div class="space-y-6">
                    <!-- Privacy Permission Card -->
                    <div
                        class="bg-surface-container p-7 rounded-[24px]"
                    >
                        <div class="flex flex-wrap items-center gap-3 mb-3">
                            <h3 class="text-on-surface font-semibold text-lg">
                                Privacy (chrome.privacy)
                            </h3>
                            <span class="px-3 py-0.5 text-xs font-medium rounded-full bg-tertiary-container text-on-tertiary-container">
                                Chrome Alert:"Change your privacy-related settings"
                            </span>
                        </div>
                        <p class="text-on-surface-variant leading-relaxed text-base">
                            <strong class="text-on-surface-variant">Why Chrome displays this alert:</strong> 
                            Chrome prompts this warning whenever an extension interacts with browser privacy settings.
                            <br /><br />
                            <strong class="text-on-surface-variant">How Privé uses it:</strong> 
                            Privé accesses this permission strictly to toggle <code>chrome.privacy.services.passwordSavingEnabled</code> 
                            to disabled. This turns off Chrome's default, unencrypted"Save password?" prompt, preventing 
                            conflicting duplicate dialogs and ensuring your credentials stay encrypted inside Privé rather than being stored in plaintext browser autofill. Privé <strong class="text-on-surface-variant">never</strong> modifies your search engine, tracking protection, browsing history, or any other browser privacy settings.
                        </p>
                    </div>

                    <!-- Alarms Permission Card -->
                    <div
                        class="bg-surface-container p-7 rounded-[24px]"
                    >
                        <div class="flex flex-wrap items-center gap-3 mb-3">
                            <h3 class="text-on-surface font-semibold text-lg">
                                Alarms (chrome.alarms)
                            </h3>
                            <span class="px-3 py-0.5 text-xs font-medium rounded-full bg-secondary-container text-on-secondary-container">
                                Security Timer
                            </span>
                        </div>
                        <p class="text-on-surface-variant leading-relaxed text-base">
                            Privé uses background alarms exclusively to manage the vault auto-lock timer (<code>VAULT_LOCK_TIMER</code>). 
                            If your device remains inactive for 15 minutes, this timer automatically re-locks your vault and clears decrypted keys from memory, safeguarding your data if you step away from your computer.
                        </p>
                    </div>

                    <!-- Identity Card -->
                    <div
                        class="bg-surface-container p-7 rounded-[24px]"
                    >
                        <h3 class="text-on-surface font-semibold text-lg mb-2">
                            Identity (chrome.identity)
                        </h3>
                        <p class="text-on-surface-variant leading-relaxed text-base">
                            Used to authenticate you securely via Google OAuth. We
                            process your Google Email Address and Unique User ID
                            strictly to establish your account and sync your encrypted vault.
                        </p>
                    </div>

                    <!-- Storage Card -->
                    <div
                        class="bg-surface-container p-7 rounded-[24px]"
                    >
                        <h3 class="text-on-surface font-semibold text-lg mb-2">
                            Storage (chrome.storage.local)
                        </h3>
                        <p class="text-on-surface-variant leading-relaxed text-base">
                            We use Chrome's <code>storage.local</code> API to
                            cache your encrypted vault ciphertext and preferences for
                            offline access and rapid autofill. This ciphertext remains
                            securely encrypted on your device and cannot be read without your Master PIN.
                        </p>
                    </div>

                    <!-- Host Permissions & Content Scripts -->
                    <div
                        class="bg-surface-container p-7 rounded-[24px]"
                    >
                        <div class="flex flex-wrap items-center gap-3 mb-3">
                            <h3 class="text-on-surface font-semibold text-lg">
                                Host Permissions & Content Scripts
                            </h3>
                            <span class="px-3 py-0.5 text-xs font-medium rounded-full bg-secondary-container text-on-secondary-container">
                                Chrome Alert:"Read and change all your data on the websites you visit"
                            </span>
                        </div>
                        <p class="text-on-surface-variant leading-relaxed text-base">
                            Enables Privé to inject the secure floating autofill icon next to login fields on web pages. 
                            This is strictly limited to detecting username/password fields and filling saved credentials when you prompt it to do so. Privé never monitors, logs, or tracks your general browsing activity, keystrokes, or page content.
                        </p>
                    </div>

                    <!-- ActiveTab Card -->
                    <div
                        class="bg-surface-container p-7 rounded-[24px]"
                    >
                        <h3 class="text-on-surface font-semibold text-lg mb-2">
                            ActiveTab
                        </h3>
                        <p class="text-on-surface-variant leading-relaxed text-base">
                            Grants temporary access to the currently active tab
                            only when you explicitly click or interact with the Privé extension. 
                            This allows us to detect login fields on demand without requiring persistent background observation.
                        </p>
                    </div>
                </div>
            </section>

            <section class="pt-8 border-t border-outline-variant">
                <h2
                    class="text-2xl font-bold tracking-tight text-on-surface mb-4 flex items-center gap-2"
                >
                    <span class="text-on-surface-variant text-3xl">4.</span> Contact
                </h2>
                <p class="text-on-surface-variant leading-relaxed">
                    If you have any questions or concerns regarding our privacy practices or Chrome permissions,
                    please reach out to us at: <br />
                    <a
                        href="mailto:ifeanyiaghasili@gmail.com"
                        class="text-on-surface hover:text-on-surface-variant transition-colors mt-2 inline-block font-medium"
                        >ifeanyiaghasili@gmail.com</a
                    >
                </p>
            </section>
        </div>
        </div>
    </div>
</template>

<script setup>
import PageHeader from "../components/PageHeader.vue";
import { useHead } from "@unhead/vue";

useHead({
    title: "Privacy Policy",
    meta: [
        {
            name: "description",
            content:
                "Privé Privacy Policy: Discover how our zero-knowledge password manager protects your data, uses local AES encryption, and handles Chrome extension permissions and alerts.",
        },
    ],
});
</script>