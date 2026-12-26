[GtkTemplate(ui = "/net/kotontrion/libkompass/ui/bluetooth-device.ui")]
public class Kompass.BluetoothDevice : Gtk.ListBoxRow {
  public AstalBluetooth.Device device { get; construct; }
  private SimpleActionGroup actions;

  [GtkChild]
  public unowned Gtk.PopoverMenu context_menu;

  [GtkChild]
  public unowned Gtk.Svg svg;

  [GtkCallback]
  public string icon_substitue(string? icon) {
    if (icon == null) {
      return "bluetooth-active";
    }
    return icon;
  }

  [GtkCallback]
  public void open_menu() {
    context_menu.popup();
  }

  [GtkCallback]
  public void toggle_connection() {
    if (this.device.connected) {
      this.device.disconnect_device.begin();
    } else {
      this.device.connect_device.begin();
    }
  }

  private void update_svg_state() {
    if (this.device.connected) {
      this.svg.set_state(2);
    } else if (this.device.connecting) {
      this.svg.set_state(1);
    } else {
      this.svg.set_state(0);
    }
  }

  public BluetoothDevice(AstalBluetooth.Device device) {
    Object(device: device);
  }

  private void on_remove() {
    try {
      AstalBluetooth.get_default().adapter.remove_device(this.device);
    }
    catch (Error e) {
      warning("could not remove bluetooth device: %s\n", e.message);
    }
  }

  private void on_realize() {
    this.svg.set_frame_clock(this.get_frame_clock());
    update_svg_state();
  }

  construct {
    this.actions = new GLib.SimpleActionGroup();

    var con_action = new SimpleAction.stateful("connected", null, new Variant.boolean(device.connected));
    Signal.connect_object(con_action, "change-state", (Callback)toggle_connection, this, ConnectFlags.SWAPPED);
    this.device.bind_property("connected", con_action, "state",
                              BindingFlags.DEFAULT, (binding, srcval, ref targetval) => {
      bool src = (bool)srcval;
      targetval.set_variant(new Variant("b", src));
      return true;
    });
    this.actions.add_action(con_action);

    var rem_action = new SimpleAction("remove", null);
    Signal.connect_object(rem_action, "activate", (Callback)on_remove, this, ConnectFlags.SWAPPED);
    this.actions.add_action(rem_action);

    this.actions.add_action(
      new PropertyAction("trusted", this.device, "trusted"));
    this.actions.add_action(
      new PropertyAction("blocked", this.device, "blocked"));

    this.insert_action_group("bl-dev", this.actions);

    Signal.connect_object(this.device, "notify", (Callback)update_svg_state, this, ConnectFlags.SWAPPED);
    Signal.connect_object(this, "realize", (Callback)on_realize, this, ConnectFlags.SWAPPED);
  }
}
