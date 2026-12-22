<script setup lang="ts">
defineProps<{ kind?: string, text: string }>()
</script>

<template>
  <div class="placeholder">
    <div class="kind">{{ kind || 'Screenshot' }} goes here</div>
    <div class="text">{{ text }}</div>
  </div>
</template>

<style scoped>
.placeholder {
  border: 3px dashed #d97706;
  background: #fffbeb;
  color: #78350f;
  border-radius: 12px;
  padding: 1.2rem 1.5rem;
  margin: 0.8rem 0;
  text-align: center;
}
.kind { font-weight: 700; text-transform: uppercase; letter-spacing: .05em; font-size: .8em; }
.text { margin-top: .3rem; font-size: 1em; }
</style>
