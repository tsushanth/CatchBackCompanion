// Entry point Expo looks for when this plugin is named in app.config.js.
// Built TypeScript source lives in ./build/withPackRipCountdown.js; we
// require it lazily so the plugin can be developed in TS without forcing
// consumers to install a build step.
module.exports = require('./build/withPackRipCountdown').default;
