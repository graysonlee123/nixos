{
  services.gnome.gnome-keyring.enable = true;
  # No SSH agent: keys are passphrase-less, and gcr auto-loads every key in
  # ~/.ssh, so clients offer them all and trip sshd MaxAuthTries.
  services.gnome.gcr-ssh-agent.enable = false;
  security.pam.services.login.enableGnomeKeyring = true;
  security.pam.services.greetd.enableGnomeKeyring = true;
}
