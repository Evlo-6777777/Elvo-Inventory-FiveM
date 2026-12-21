InvCfg = {}

InvCfg.OpenKey = 'F2'
InvCfg.MaxWeight = 24.0
InvCfg.DropRadius = 2.5
InvCfg.PickupRadius = 3.0
InvCfg.DefaultDropAmount = 1
InvCfg.MaxDropAmount = 500
InvCfg.RequestCooldown = 300 -- ms zwischen Aktionen pro Spieler
InvCfg.SaveInterval = 120000 -- alle 2 Minuten automatisch sichern
InvCfg.AllowDrop = true
InvCfg.Debug = false

InvCfg.Items = {
    cash   = { label = 'Cash',   weight = 0.0, icon = '💵', maxStack = 1000000 },
    phone  = { label = 'Phone',  weight = 0.4, icon = '📱', maxStack = 1 },
    water  = { label = 'Water',  weight = 0.5, icon = '💧', maxStack = 20 },
    bread  = { label = 'Bread',  weight = 0.3, icon = '🍞', maxStack = 20 },
    pistol = { label = 'Pistol', weight = 2.5, icon = '🔫', maxStack = 1 }
}
