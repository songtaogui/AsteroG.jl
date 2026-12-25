import { defineConfig } from 'vitepress'
import { withMermaid } from 'vitepress-plugin-mermaid'

const baseTemp = { base: 'REPLACE_ME_DOCUMENTER_VITEPRESS' }

export default withMermaid(defineConfig({
  base: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
  title: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
  description: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
  outDir: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
  cleanUrls: true,
  mermaid: { securityLevel: 'strict', flowchart: { useMaxWidth: true } },
  head: [['link', { rel: 'icon', type: 'image/svg+xml', href: `${baseTemp.base}logo.svg` }]],
  themeConfig: {
    logo: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
    nav: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
    sidebar: 'REPLACE_ME_DOCUMENTER_VITEPRESS',
    outline: [2, 3],
    search: { provider: 'local' },
    footer: { message: 'Explicit statistics. Composable graphics.' }
  }
}))
