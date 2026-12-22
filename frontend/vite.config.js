import { defineConfig, loadEnv } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig(({ mode }) => ({
  plugins: [react()],
  server: {
    port: 5173,
    proxy: {
      '/api': {
        target: loadEnv(mode, process.cwd(), 'ORDER_API_URL').ORDER_API_URL || 'http://localhost:8080',
        changeOrigin: true,
      },
    },
  },
}))
