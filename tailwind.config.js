module.exports = {
  future: {
    hoverOnlyWhenSupported: true
  },
  plugins: [
    require('daisyui')
  ],
  daisyui: {
    themes: [
      {
        docuseal: {
          'color-scheme': 'light',
          primary: '#e4e0e1',
          secondary: '#ef9fbc',
          accent: '#eeaf3a',
          neutral: '#291334',
          'base-100': '#faf7f5',
          'base-200': '#efeae6',
          'base-300': '#e7e2df',
          'base-content': '#291334',
          '--rounded-btn': '1.9rem',
          '--tab-border': '2px',
          '--tab-radius': '.5rem'
        }
      },
      {
        missrevolution: {
          'color-scheme': 'light',
          primary: '#ffb627',
          'primary-content': '#242424',
          secondary: '#fff5df',
          'secondary-content': '#242424',
          accent: '#ffb627',
          'accent-content': '#242424',
          neutral: '#ffb627',
          'neutral-focus': '#e0900f',
          'neutral-content': '#242424',
          'base-100': '#ffffff',
          'base-200': '#f6f6f6',
          'base-300': '#e6e6e6',
          'base-content': '#242424',
          info: '#6b6b6b',
          success: '#236447',
          warning: '#ffb627',
          error: '#b93636',
          '--rounded-box': '0.75rem',
          '--rounded-btn': '0.5rem',
          '--rounded-badge': '0.375rem',
          '--animation-btn': '0',
          '--animation-input': '0',
          '--btn-text-case': 'none',
          '--btn-focus-scale': '1',
          '--border-btn': '1px',
          '--tab-border': '2px',
          '--tab-radius': '0.5rem'
        }
      }
    ]
  }
}
