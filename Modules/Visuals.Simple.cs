using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace WinOpt.Visuals
{
    public class SimpleCard : Control
    {
        public string Title { get; set; }
        public string SubTitle { get; set; }
        public string CategoryText { get; set; }
        public string BadgeText { get; set; }
        public string IconKey { get; set; }
        public Image ToolIcon { get; set; }
        public bool IsActive { get; set; }
        public bool IsHover { get; set; }
        public float FontScale { get; set; }

        // Scaling is applied to geometry only. Font point sizes already scale
        // because the process is DPI aware, so multiplying them would double-scale.
        public float UiScale { get; set; }

        public Color BackColor2 { get; set; }
        public Color BorderColor { get; set; }
        public Color TextColor { get; set; }
        public Color MutedColor { get; set; }
        public Color FaintColor { get; set; }
        public Color IconBackColor { get; set; }
        public Color IconForeColor { get; set; }
        public Color BadgeBackColor { get; set; }
        public Color AccentColor { get; set; }

        public SimpleCard()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint | ControlStyles.ResizeRedraw, true);
            UiScale = 1f;
            FontScale = 1f;
            BackColor2 = Color.White;
            BorderColor = Color.FromArgb(228, 231, 236);
            TextColor = Color.FromArgb(17, 24, 39);
            MutedColor = Color.FromArgb(102, 112, 133);
            FaintColor = Color.FromArgb(152, 162, 179);
            IconBackColor = Color.FromArgb(239, 242, 246);
            IconForeColor = Color.FromArgb(37, 99, 235);
            BadgeBackColor = Color.FromArgb(241, 243, 247);
            AccentColor = Color.FromArgb(37, 99, 235);
            IconKey = "tool";
            Title = "";
            SubTitle = "";
            CategoryText = "";
            BadgeText = "";
        }

        public SimpleCard(Font font) : this()
        {
            if (font != null) { this.Font = font; }
        }

        private float P(float value) { return value * UiScale; }

        protected override void OnMouseEnter(EventArgs e)
        {
            IsHover = true;
            Invalidate();
            base.OnMouseEnter(e);
        }

        protected override void OnMouseLeave(EventArgs e)
        {
            IsHover = false;
            Invalidate();
            base.OnMouseLeave(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;

            RectangleF bounds = new RectangleF(P(0.5f), P(0.5f), this.Width - P(1f), this.Height - P(1f));
            bool emphasize = IsActive || IsHover;
            Color border = emphasize ? AccentColor : BorderColor;
            float borderWidth = emphasize ? P(2f) : P(1f);
            WinOptVisuals.FillRounded(g, bounds, P(10f), BackColor2);
            WinOptVisuals.DrawRounded(g, bounds, P(10f), border, borderWidth);

            float tile = P(40f);
            RectangleF tileRect = new RectangleF(P(14f), P(14f), tile, tile);
            WinOptVisuals.FillRounded(g, tileRect, P(9f), IconBackColor);
            if (ToolIcon != null)
            {
                float iconSize = tile * 0.66f;
                g.DrawImage(ToolIcon, new RectangleF(tileRect.X + (tile - iconSize) / 2f, tileRect.Y + (tile - iconSize) / 2f, iconSize, iconSize));
            }
            else
            {
                WinOptVisuals.DrawIcon(g, IconKey, new RectangleF(tileRect.X + P(9f), tileRect.Y + P(9f), tile - P(18f), tile - P(18f)), IconForeColor, P(1.7f));
            }

            float textX = tileRect.Right + P(12f);
            int textW = (int)Math.Max(10f, this.Width - textX - P(14f));
            int left = (int)textX;

            using (Font titleFont = new Font(this.Font.FontFamily, FontScale * 11f, FontStyle.Bold))
            using (Font subFont = new Font(this.Font.FontFamily, FontScale * 9.5f))
            using (Font smallFont = new Font(this.Font.FontFamily, FontScale * 9f))
            {
                TextFormatFlags single = TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.VerticalCenter;
                TextRenderer.DrawText(g, Title ?? "", titleFont,
                    new Rectangle(left, (int)P(12f), textW, (int)P(22f)), TextColor, single);

                TextFormatFlags wrapped = TextFormatFlags.NoPadding | TextFormatFlags.WordBreak | TextFormatFlags.EndEllipsis;
                TextRenderer.DrawText(g, SubTitle ?? "", subFont,
                    new Rectangle(left, (int)P(36f), textW, (int)P(36f)), MutedColor, wrapped);

                int categoryW = (int)(textW * 0.62f);
                TextRenderer.DrawText(g, CategoryText ?? "", smallFont,
                    new Rectangle((int)P(14f), this.Height - (int)P(27f), categoryW, (int)P(18f)), FaintColor, single);

                if (!String.IsNullOrEmpty(BadgeText))
                {
                    Size badgeSize = TextRenderer.MeasureText(g, BadgeText, smallFont, Size.Empty, TextFormatFlags.NoPadding);
                    float bw = badgeSize.Width + P(14f);
                    float bh = P(19f);
                    float bx = this.Width - P(14f) - bw;
                    float by = this.Height - P(28f);
                    WinOptVisuals.FillRounded(g, new RectangleF(bx, by, bw, bh), bh / 2f, BadgeBackColor);
                    TextRenderer.DrawText(g, BadgeText, smallFont,
                        new Rectangle((int)bx, (int)by, (int)bw, (int)bh), MutedColor,
                        TextFormatFlags.NoPadding | TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine);
                }
            }
            base.OnPaint(e);
        }
    }

    public class SimpleNavItem : Control
    {
        public string TextValue { get; set; }
        public int Count { get; set; }
        public bool IsActive { get; set; }
        public string IconKey { get; set; }
        public float UiScale { get; set; }
        public float FontScale { get; set; }

        public Color ActiveBackColor { get; set; }
        public Color ActiveTextColor { get; set; }
        public Color TextColor { get; set; }
        public Color MutedColor { get; set; }
        public Color HoverBackColor { get; set; }
        public Color AccentColor { get; set; }

        private bool hover;

        public SimpleNavItem()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint | ControlStyles.ResizeRedraw, true);
            UiScale = 1f;
            FontScale = 1f;
            TextValue = "";
            IconKey = "folder";
            ActiveBackColor = Color.FromArgb(234, 241, 253);
            ActiveTextColor = Color.FromArgb(37, 99, 235);
            TextColor = Color.FromArgb(52, 64, 84);
            MutedColor = Color.FromArgb(152, 162, 179);
            HoverBackColor = Color.FromArgb(243, 246, 250);
            AccentColor = Color.FromArgb(37, 99, 235);
        }

        public SimpleNavItem(Font font) : this()
        {
            if (font != null) { this.Font = font; }
        }

        private float P(float value) { return value * UiScale; }

        protected override void OnMouseEnter(EventArgs e)
        {
            hover = true;
            Invalidate();
            base.OnMouseEnter(e);
        }

        protected override void OnMouseLeave(EventArgs e)
        {
            hover = false;
            Invalidate();
            base.OnMouseLeave(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            if (IsActive)
            {
                WinOptVisuals.FillRounded(g, new RectangleF(P(0.5f), P(0.5f), this.Width - P(1f), this.Height - P(1f)), P(7f), ActiveBackColor);
                using (SolidBrush bar = new SolidBrush(AccentColor))
                {
                    g.FillRectangle(bar, P(1f), P(6f), P(3f), this.Height - P(12f));
                }
            }
            else if (hover)
            {
                WinOptVisuals.FillRounded(g, new RectangleF(P(0.5f), P(0.5f), this.Width - P(1f), this.Height - P(1f)), P(7f), HoverBackColor);
            }

            Color fg = IsActive ? ActiveTextColor : TextColor;
            WinOptVisuals.DrawIcon(g, IconKey, new RectangleF(P(11f), (this.Height - P(16f)) / 2f, P(16f), P(16f)), fg, P(1.6f));
            using (Font font = new Font(this.Font.FontFamily, FontScale * 10f, IsActive ? FontStyle.Bold : FontStyle.Regular))
            using (Font countFont = new Font(this.Font.FontFamily, FontScale * 9f))
            {
                TextFormatFlags single = TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.VerticalCenter;
                int textW = (int)Math.Max(10f, this.Width - P(78f));
                TextRenderer.DrawText(g, TextValue ?? "", font,
                    new Rectangle((int)P(36f), 0, textW, this.Height), fg, single);
                if (Count > 0)
                {
                    string countText = Count.ToString();
                    TextRenderer.DrawText(g, countText, countFont,
                        new Rectangle((int)(this.Width - P(38f)), 0, (int)P(30f), this.Height), MutedColor,
                        TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.Right | TextFormatFlags.VerticalCenter);
                }
            }
            base.OnPaint(e);
        }
    }
}
