module.exports = (request, options) => {
  if (request === 'tgui-core' || request.startsWith('tgui-core/')) {
    return options.defaultResolver(request, {
      ...options,
      conditions: ['import', 'default', 'browser'],
    });
  }
  return options.defaultResolver(request, options);
};
