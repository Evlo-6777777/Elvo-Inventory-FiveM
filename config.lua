InvCfg = {}

InvCfg.OpenKey = 'F2'
InvCfg.MaxWeight = 24.0
InvCfg.DropRadius = 2.5
InvCfg.DefaultDropAmount = 1

-- item catalog (label, weight, optional image url or relative path in html/img/) if you wont
InvCfg.Items = {
    cash = { label = 'Cash', weight = 0.0, icon = '💵' },
    phone = { label = 'Phone', weight = 0.4, icon = '📱' },
    water = { label = 'Water', weight = 0.5, icon = '💧' },
    bread = { label = 'Bread', weight = 0.3, icon = '🍞' },
    pistol = { label = 'Pistol', weight = 2.5, icon = '🔫' }
}
