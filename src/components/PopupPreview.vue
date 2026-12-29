<template>
    <!-- A picture of the extension's Passwords page, with made-up logins. -->
    <div class="popup" role="img" aria-label="The Privé extension showing a list of saved logins">
        <div class="top">
            <div class="bar">
                <img src="/prive.svg" alt="" />
                <span class="on">Passwords</span><span>Shared</span>
                <span class="icon">settings</span><span class="icon">lock</span>
            </div>
            <div class="find"><span class="icon">search</span></div>
        </div>
        <p>My vault</p>
        <div class="group-list">
            <div v-for="[site, user] in logins" :key="site + user" class="row">
                <span class="avatar">{{ site[0].toUpperCase() }}</span>
                <span class="grow"><strong>{{ site }}</strong><small>{{ user }}</small></span>
                <span class="icon">more_vert</span>
            </div>
        </div>
    </div>
</template>

<script setup>
const logins = [
    ["harbor.example", "maya@mail.example"], ["harbor.example", "bookings@studio.example"],
    ["inkwell.example", "maya@mail.example"], ["lantern.example", "maya@mail.example"],
    ["northfold.example", "maya.reads"], ["orchard.example", "maya@studio.example"],
    ["pinecone.example", "maya@mail.example"], ["quarry.example", "bookings@studio.example"],
];
</script>

<style scoped>
.popup { container-type: inline-size; width: 100%; max-width: 360px; padding: 12px 14px 0; overflow: hidden; background: var(--surface); color: var(--on-surface); font-size: 13px; line-height: 1.4; text-align: left; }
.top { display: flex; justify-content: center; gap: 8px; }
.bar, .find { display: flex; align-items: center; height: 46px; border-radius: 28px; box-shadow: var(--float); }
.bar { gap: 6px; padding: 0 6px; background: var(--surface-container-highest); color: var(--on-surface-variant); }
.bar img { width: 21px; margin: 0 5px; }
.bar span:not(.icon) { padding: 8px 10px; font-size: 12px; font-weight: 600; }
.bar .on { border-radius: 20px; background: var(--primary); color: var(--on-primary); }
.bar .icon { display: grid; flex: none; place-items: center; width: 34px; height: 34px; }
.find { flex: none; justify-content: center; width: 46px; background: var(--primary-container); color: var(--on-primary-container); }
p { margin: 14px 4px 6px; color: var(--primary); font-size: 11.5px; font-weight: 600; }
.row { display: flex; align-items: center; gap: 11px; min-height: 50px; padding: 6px 11px; }
.row .avatar { width: 32px; height: 32px; }
.grow { flex: 1; min-width: 0; }
strong, small { display: block; overflow: hidden; font-weight: 600; text-overflow: ellipsis; white-space: nowrap; }
@container (max-width: 310px) {
    .top { gap: 6px; }
    .bar { padding: 0 3px; }
    .bar img { width: 18px; margin: 0 3px; }
    .bar span:not(.icon) { padding: 7px; font-size: 11px; }
    .bar { gap: 2px; }
    .bar .icon { width: 30px; height: 30px; font-size: 18px; }
    .find { width: 42px; }
    .bar, .find { height: 42px; }
}
@container (max-width: 265px) {
    .bar .icon { display: none; }
}
small { color: var(--on-surface-variant); font-size: 11.5px; font-weight: 400; }
</style>
