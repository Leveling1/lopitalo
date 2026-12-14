-- Flutter envoie « iOS » ; conserver aussi la graphie historique « ios ».
-- Une opération d'appareil refusée annule tout le lot, même relayé par Android.
alter table public.devices drop constraint devices_platform_check;
alter table public.devices add constraint devices_platform_check
 check(platform in ('android','ios','iOS','web','macOS','macos','windows','linux','fuchsia'));
