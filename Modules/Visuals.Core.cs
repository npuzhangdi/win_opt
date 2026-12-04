using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace WinOpt.Visuals
{
    public static class Native
    {
        [DllImport("user32.dll")]
        public static extern bool SetProcessDPIAware();

        [DllImport("user32.dll")]
        public static extern bool ReleaseCapture();

        [DllImport("user32.dll")]
        public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, string lParam);

        [DllImport("dwmapi.dll")]
        public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int attrValue, int attrSize);

        [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
        public static extern int SetCurrentProcessExplicitAppUserModelID(string appId);

        [DllImport("user32.dll")]
        public static extern IntPtr LoadImage(IntPtr hinst, string name, uint type, int cx, int cy, uint load);

        [DllImport("user32.dll")]
        public static extern bool DestroyIcon(IntPtr icon);

        public const int WM_SETICON = 0x80;
        public const int ICON_SMALL = 0;
        public const int ICON_BIG = 1;
        public const int ICON_SMALL2 = 2;
        public const uint IMAGE_ICON = 1;
        public const uint LR_LOADFROMFILE = 0x10;
        public const uint LR_DEFAULTSIZE = 0x40;

        public const int WM_NCLBUTTONDOWN = 0xA1;
        public const int HTCAPTION = 0x2;

        /// <summary>
        /// Gives the process its own taskbar identity. Without this every
        /// powershell.exe window shares the PowerShell console identity, so the
        /// taskbar shows the terminal icon instead of the window icon.
        /// </summary>
        public static void SetAppUserModelId(string appId)
        {
            try
            {
                if (!string.IsNullOrEmpty(appId))
                {
                    SetCurrentProcessExplicitAppUserModelID(appId);
                }
            }
            catch { }
        }

        public static void DragWindow(IntPtr handle)
        {
            try
            {
                ReleaseCapture();
                SendMessage(handle, WM_NCLBUTTONDOWN, (IntPtr)HTCAPTION, IntPtr.Zero);
            }
            catch { }
        }

        /// <summary>
        /// Pushes an .ico file straight into the window's small and big icon slots.
        /// Form.Icon alone is not enough for a borderless shell form: the taskbar
        /// keeps showing the hosting process icon unless WM_SETICON is sent.
        /// </summary>
        public static void ApplyWindowIcon(Form form, string icoPath)
        {
            if (form == null || string.IsNullOrEmpty(icoPath) || !System.IO.File.Exists(icoPath)) { return; }
            try
            {
                if (!form.IsHandleCreated) { return; }
                int smallCx = GetSystemMetrics(49); // SM_CXSMICON
                int smallCy = GetSystemMetrics(50); // SM_CYSMICON
                if (smallCx <= 0) { smallCx = 16; }
                if (smallCy <= 0) { smallCy = 16; }

                IntPtr small = LoadImage(IntPtr.Zero, icoPath, IMAGE_ICON, smallCx, smallCy, LR_LOADFROMFILE);
                IntPtr big = LoadImage(IntPtr.Zero, icoPath, IMAGE_ICON, 0, 0, LR_LOADFROMFILE | LR_DEFAULTSIZE);
                if (small != IntPtr.Zero)
                {
                    SendMessage(form.Handle, WM_SETICON, (IntPtr)ICON_SMALL, small);
                    SendMessage(form.Handle, WM_SETICON, (IntPtr)ICON_SMALL2, small);
                }
                if (big != IntPtr.Zero)
                {
                    SendMessage(form.Handle, WM_SETICON, (IntPtr)ICON_BIG, big);
                }
                // Deliberately not destroyed: the window owns these handles now and
                // frees them when it goes away.
            }
            catch { }
        }

        [DllImport("user32.dll")]
        public static extern int GetSystemMetrics(int index);

        public static void SetCueBanner(TextBox box, string text)
        {
            try
            {
                if (box != null && box.IsHandleCreated)
                {
                    SendMessage(box.Handle, 0x1501, (IntPtr)1, text);
                }
            }
            catch { }
        }
    }

    public class WinOptShellForm : Form
    {
        public int ResizeBorder { get; set; }
        public bool UseSkin { get; set; }
        public Color SkinBorderColor { get; set; }

        public WinOptShellForm()
        {
            UseSkin = false;
            SkinBorderColor = Color.FromArgb(203, 213, 225);
            ResizeBorder = 6;
            FormBorderStyle = FormBorderStyle.None;
            DoubleBuffered = true;
            SetStyle(ControlStyles.ResizeRedraw, true);
            SetStyle(ControlStyles.OptimizedDoubleBuffer, true);
            SetStyle(ControlStyles.AllPaintingInWmPaint, true);
        }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ClassStyle = cp.ClassStyle | 0x20000;
                return cp;
            }
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            try
            {
                int preference = 2;
                Native.DwmSetWindowAttribute(this.Handle, 33, ref preference, sizeof(int));
            }
            catch { }
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == 0x84)
            {
                base.WndProc(ref m);
                if ((int)m.Result == 1 && this.WindowState == FormWindowState.Normal)
                {
                    long raw = m.LParam.ToInt64();
                    int sx = (short)(raw & 0xFFFF);
                    int sy = (short)((raw >> 16) & 0xFFFF);
                    Point p = this.PointToClient(new Point(sx, sy));
                    bool left = p.X <= ResizeBorder;
                    bool right = p.X >= this.ClientSize.Width - ResizeBorder;
                    bool top = p.Y <= ResizeBorder;
                    bool bottom = p.Y >= this.ClientSize.Height - ResizeBorder;

                    if (top && left) { m.Result = (IntPtr)13; return; }
                    if (top && right) { m.Result = (IntPtr)14; return; }
                    if (bottom && left) { m.Result = (IntPtr)16; return; }
                    if (bottom && right) { m.Result = (IntPtr)17; return; }
                    if (left) { m.Result = (IntPtr)10; return; }
                    if (right) { m.Result = (IntPtr)11; return; }
                    if (top) { m.Result = (IntPtr)12; return; }
                    if (bottom) { m.Result = (IntPtr)15; return; }
                }
                return;
            }
            base.WndProc(ref m);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            Color border = WinOptVisuals.SkinBorderColor;
            using (Pen pen = new Pen(border, 1))
            {
                e.Graphics.DrawRectangle(pen, 0, 0, this.Width - 1, this.Height - 1);
            }
        }
    }

    public class WinOptPanel : Panel
    {
        public WinOptPanel()
        {
            DoubleBuffered = true;
            SetStyle(ControlStyles.OptimizedDoubleBuffer, true);
            SetStyle(ControlStyles.AllPaintingInWmPaint, true);
        }
    }

    public class WinOptFlowPanel : FlowLayoutPanel
    {
        public WinOptFlowPanel()
        {
            DoubleBuffered = true;
            SetStyle(ControlStyles.OptimizedDoubleBuffer, true);
            SetStyle(ControlStyles.AllPaintingInWmPaint, true);
        }
    }

    public static partial class WinOptVisuals
    {
        public static float DpiScale = 1f;
        public static bool UseSkin = false;
        public static Color SkinTextColor = Color.FromArgb(15, 23, 42);
        public static Color SkinMutedColor = Color.FromArgb(100, 116, 139);
        public static Color SkinSurfaceColor = Color.FromArgb(248, 250, 252);
        public static Color SkinBorderColor = Color.FromArgb(226, 232, 240);

        public static GraphicsPath RoundedRect(RectangleF bounds, float radius)
        {
            GraphicsPath path = new GraphicsPath();
            if (radius <= 0.1f)
            {
                path.AddRectangle(bounds);
                return path;
            }
            float d = radius * 2f;
            if (d > bounds.Width) { d = bounds.Width; }
            if (d > bounds.Height) { d = bounds.Height; }
            path.AddArc(bounds.X, bounds.Y, d, d, 180, 90);
            path.AddArc(bounds.Right - d, bounds.Y, d, d, 270, 90);
            path.AddArc(bounds.Right - d, bounds.Bottom - d, d, d, 0, 90);
            path.AddArc(bounds.X, bounds.Bottom - d, d, d, 90, 90);
            path.CloseFigure();
            return path;
        }

        public static void FillRounded(Graphics g, RectangleF bounds, float radius, Color color)
        {
            using (GraphicsPath path = RoundedRect(bounds, radius))
            using (SolidBrush brush = new SolidBrush(color))
            {
                g.FillPath(brush, path);
            }
        }

        public static void DrawRounded(Graphics g, RectangleF bounds, float radius, Color color, float width)
        {
            RectangleF inner = new RectangleF(bounds.X + 0.5f, bounds.Y + 0.5f, bounds.Width - 1f, bounds.Height - 1f);
            using (GraphicsPath path = RoundedRect(inner, radius))
            using (Pen pen = new Pen(color, width))
            {
                pen.Alignment = PenAlignment.Center;
                g.DrawPath(pen, path);
            }
        }

        public static Bitmap CreateIconBitmap(string key, int size, Color color)
        {
            Bitmap bitmap = new Bitmap(size, size);
            using (Graphics g = Graphics.FromImage(bitmap))
            {
                g.SmoothingMode = SmoothingMode.AntiAlias;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                DrawIcon(g, key, new RectangleF(1, 1, size - 2, size - 2), color, Math.Max(1.4f, size / 13f));
            }
            return bitmap;
        }

        public static Bitmap CreateIconTile(string key, int size, Color color, Color fill, float radius)
        {
            Bitmap bitmap = new Bitmap(size, size);
            using (Graphics g = Graphics.FromImage(bitmap))
            {
                g.SmoothingMode = SmoothingMode.AntiAlias;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                FillRounded(g, new RectangleF(0, 0, size, size), radius, fill);
                float pad = size * 0.24f;
                DrawIcon(g, key, new RectangleF(pad, pad, size - pad * 2, size - pad * 2), color, Math.Max(1.3f, size / 15f));
            }
            return bitmap;
        }

        public static Color Mix(Color a, Color b, float amount)
        {
            if (amount < 0) { amount = 0; }
            if (amount > 1) { amount = 1; }
            return Color.FromArgb(
                (int)(a.A + (b.A - a.A) * amount),
                (int)(a.R + (b.R - a.R) * amount),
                (int)(a.G + (b.G - a.G) * amount),
                (int)(a.B + (b.B - a.B) * amount));
        }
    }
}
