using System;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using MediaBrowser.Common.Plugins;
using MediaBrowser.Controller;
using MediaBrowser.Controller.Plugins;
using MediaBrowser.Model.Plugins;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Jellyfin.Plugin.MissingPrimaryImages;

/// <summary>Registers the plugin's services with Jellyfin.</summary>
public class ServiceRegistrator : IPluginServiceRegistrator
{
    public void RegisterServices(IServiceCollection serviceCollection, IServerApplicationHost applicationHost)
        => serviceCollection.AddHostedService<OldNameRemover>();
}

/// <summary>
/// Clears out versions from when this plugin was called Missing Primary Images (12.0.0.0 and 10.11.0.0).
/// Jellyfin only deletes old versions that have the same name as the newest one.
/// </summary>
public sealed class OldNameRemover : IHostedService
{
    private readonly IPluginManager _plugins;
    private readonly ILogger<OldNameRemover> _logger;

    public OldNameRemover(IPluginManager plugins, ILogger<OldNameRemover> logger)
    {
        _plugins = plugins;
        _logger = logger;
    }

    public Task StartAsync(CancellationToken cancellationToken)
    {
        var plugin = Plugin.Instance;
        if (plugin is null)
        {
            return Task.CompletedTask;
        }

        foreach (var old in _plugins.Plugins
            .Where(p => p.Id == plugin.Id && p.Name != plugin.Name && p.Version < plugin.Version && Directory.Exists(p.Path))
            .ToList())
        {
            try
            {
                // With the same name, Jellyfin deletes it by itself at the next start, whatever happens below.
                old.Manifest.Name = plugin.Name;
                _plugins.SaveManifest(old.Manifest, old.Path);

                // One that is loaded beside this one has to stay until then: removing it would turn this one off.
                if (old.Instance is null && old.Manifest.Status != PluginStatus.Deleted)
                {
                    _plugins.RemovePlugin(old);
                    _logger.LogInformation("Removed version {Version}, from before this plugin was renamed", old.Version);
                }
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Couldn't remove version {Version} from before this plugin was renamed. It's tried again at the next start", old.Version);
            }
        }

        return Task.CompletedTask;
    }

    public Task StopAsync(CancellationToken cancellationToken) => Task.CompletedTask;
}
