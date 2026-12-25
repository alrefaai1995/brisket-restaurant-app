// ألوان وخطوط الموقع. طريقة إعادة التوليد في website/README.md
const config = {
  theme: {
    extend: {
      colors: {
        obsidian: '#0A0807',
        charcoal: '#14110F',
        ember: '#E05A2B',
        gold: '#E5A93C',
        crimson: '#9E331D',
        tealbrand: '#003B46',
        sand: '#AEA295',
        ivory: '#F7F2EC'
      },
      fontFamily: {
        arabic: ['Cairo', 'sans-serif'],
        latin: ['Inter', 'sans-serif']
      }
    }
  }
};

config.content = ['./index.html'];

module.exports = config;
