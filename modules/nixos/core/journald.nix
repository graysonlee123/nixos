{
  services.journald.settings.Journal = {
    SystemMaxUse = "512M";
    SystemKeepFree = "128M";
    MaxRetentionSec = "1week";
    MaxFileSec = "1week";
  };
}
