[GtkTemplate(ui = "/net/kotontrion/libkompass/ui/notification.ui")]
public class Kompass.Notification : Gtk.ListBoxRow, Adw.Swipeable {
  public AstalNotifd.Notification notification { get; construct set; }

  private Adw.SwipeTracker swipe_tracker;
  private Adw.SpringAnimation animation;
  private Gtk.CssProvider css_prov;

  public bool is_popup { get; construct set; default = false; }

  private double _sp = 0;
  public double swipe_progress {
    get { return _sp; }
    set {
      _sp = value;
      var s = value.abs();
      this.css_prov.load_from_string(@"* { 
          --swipe_progress: $(value.abs()); 
          --swipe: $(s); 
          }");
    }
  }

  [GtkChild]
  private unowned Gtk.Box box;

  [GtkChild]
  private unowned Gtk.Box actions;

  [GtkCallback]
  public string time(int64 t) {
    DateTime dt = new DateTime.from_unix_local(t);

    return dt.format("%T");
  }

  [GtkCallback]
  public void close() {
    this.notification.dismiss();
  }

  private static void on_action_clicked(Gtk.Button btn, Notification self) {
    string? id = btn.get_data<string>("action-id");
    if (id != null) {
      self.notification.invoke(id);
    }
  }

  private void setup_actions() {
    notification.actions.@foreach(a => {
      Gtk.Button action = new Gtk.Button();
      action.label = a.label;
      action.set_data<string>("action-id", a.id);
      Signal.connect_object(action, "clicked", (Callback)on_action_clicked, this, (ConnectFlags)0);
      action.hexpand = true;
      action.add_css_class("notification-action");
      this.actions.append(action);
    });
  }

  public double get_cancel_progress() {
    return 0;
  }

  public double get_distance() {
    return this.get_width();
  }

  public double get_progress() {
    return swipe_progress;
  }

  public double[] get_snap_points() {
    return { -1, 0, 1 };
  }

  public Gdk.Rectangle get_swipe_area(Adw.NavigationDirection navigation_direction, bool is_drag) {
    return {
             0,
             0,
             this.get_width(),
             this.get_height()
    };
  }

  private void on_animation_done() {
    this.animation = null;
    if (swipe_progress != 0) {
      this.notification.dismiss();
    }
  }

  private void on_end_swipe(double v, double t) {
    var target = new Adw.CallbackAnimationTarget((val) => {
      swipe_progress = val;
      box.set_margin_start((int)(this.get_width() * val));
      box.set_margin_end((int)(-this.get_width() * val));
    });
    this.animation = new Adw.SpringAnimation(this, swipe_progress, t, new Adw.SpringParams(0.7, 1.0, 50.0), target) {
      initial_velocity = v,
      clamp = t != 0
    };
    Signal.connect_object(this.animation, "done", (Callback)on_animation_done, this, ConnectFlags.SWAPPED);
    this.animation.play();
  }

  private void on_begin_swipe() {
    if (this.animation != null) {
      this.animation.pause();
      this.animation = null;
    }
  }

  private void on_update_swipe(double p) {
    this.swipe_progress = p;
    box.set_margin_start((int)(this.get_width() * p));
    box.set_margin_end((int)(-this.get_width() * p));
  }

  construct {
    this.css_prov = new Gtk.CssProvider();
    this.get_style_context()
      .add_provider(this.css_prov, Gtk.STYLE_PROVIDER_PRIORITY_USER);

    this.swipe_tracker = new Adw.SwipeTracker(this);
    this.swipe_tracker.allow_mouse_drag = true;
    Signal.connect_object(this.swipe_tracker, "end-swipe", (Callback)on_end_swipe, this, ConnectFlags.SWAPPED);
    Signal.connect_object(this.swipe_tracker, "begin-swipe", (Callback)on_begin_swipe, this, ConnectFlags.SWAPPED);
    Signal.connect_object(this.swipe_tracker, "update-swipe", (Callback)on_update_swipe, this, ConnectFlags.SWAPPED);
    this.setup_actions();
  }

  public Notification(AstalNotifd.Notification notification) {
    Object(notification: notification);
  }
}
