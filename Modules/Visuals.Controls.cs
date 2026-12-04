using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace WinOpt.Visuals
{
    public class WinOptToolCard : Control
    {
        private bool hover;
        private bool focused;
        private Font titleFont;
        private Font descFont;
        private Font badgeFont;

        public string Title { get; set; }
        public string Description { get; set; }
        public string IconKey { get; set; }
        public string BadgeText { get; set; }
        public Image IconImage { get; set; }
        public Color AccentColor { get; set; }
        public bool IsCustom { get; set; }

        // v4 额外属性（与 WinOpt.ps1 对齐）
        public string NameText { get { return Title; } set { Title = value; } }
        public string DescText { get { return Description; } set { Description = value; } }
        public string CardCategory { get; set; }
        public bool CardAdmin { get; set; }
        public bool CardIs64 { get; set; }
        public bool CardIsLink { get; set; }

        // 主题色（由 WinOpt.ps1 统一设置；未设置时回退到硬编码色）
        public Color? CardFillColor { get; set; }
        public Color? CardBorderColor { get; set; }
        public Color? CardTextColor { get; set; }
        public Color? CardMutedColor { get; set; }

        public WinOptToolCard(Font baseFont)
        {
            Title = string.Empty;
            Description = string.Empty;
            IconKey = "dot";
            BadgeText = string.Empty;
            AccentColor = Color.FromArgb(37, 99, 235);
            base.Font = baseFont;
            titleFont = new Font(baseFont.FontFamily, 10.0f, FontStyle.Bold);
            descFont = new Font(baseFont.FontFamily, 8.0f, FontStyle.Regular);
            badgeFont = new Font(baseFont.FontFamily, 7.5f, FontStyle.Regular);
            this.Size = new Size(216, 118);
            this.Margin = new Padding(8);
            this.Cursor = Cursors.Hand;
            this.TabStop = true;
            SetStyle(ControlStyles.UserPaint, true);
            SetStyle(ControlStyles.AllPaintingInWmPaint, true);
            SetStyle(ControlStyles.OptimizedDoubleBuffer, true);
            SetStyle(ControlStyles.SupportsTransparentBackColor, true);
            SetStyle(ControlStyles.Selectable, true);
            this.BackColor = Color.Transparent;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;

            float s = WinOptVisuals.DpiScale;
            if (s <= 0f) { s = 1f; }

            RectangleF shadow = new RectangleF(2 * s, 3 * s, this.Width - 4 * s, this.Height - 5 * s);
            WinOptVisuals.FillRounded(g, shadow, 12 * s, Color.FromArgb(12, 15, 23, 42));

            RectangleF card = new RectangleF(0.5f * s, 0.5f * s, this.Width - 1.5f * s, this.Height - 4f * s);
            Color fill = CardFillColor ?? (hover ? Color.FromArgb(248, 250, 255) : Color.White);
            Color border = CardBorderColor ?? (hover ? AccentColor : Color.FromArgb(226, 232, 240));
            WinOptVisuals.FillRounded(g, card, 12 * s, fill);
            WinOptVisuals.DrawRounded(g, card, 12 * s, border, 1.0f * s);

            if (focused)
            {
                WinOptVisuals.DrawRounded(g, new RectangleF(2.5f * s, 2.5f * s, this.Width - 5.5f * s, this.Height - 7f * s), 10 * s, Color.FromArgb(100, AccentColor), 1.4f * s);
            }

            RectangleF tile = new RectangleF(14 * s, 14 * s, 44 * s, 44 * s);
            WinOptVisuals.FillRounded(g, tile, 11 * s, Color.FromArgb(22, AccentColor));
            if (IconImage != null)
            {
                g.DrawImage(IconImage, new RectangleF(22 * s, 22 * s, 28 * s, 28 * s));
            }
            else
            {
                WinOptVisuals.DrawIcon(g, IconKey, new RectangleF(23 * s, 23 * s, 26 * s, 26 * s), AccentColor, 1.8f * s);
            }

            Rectangle titleRect = new Rectangle((int)Math.Round(70 * s), (int)Math.Round(11 * s),
                this.Width - (int)Math.Round(94 * s), (int)Math.Round(24 * s));
            TextRenderer.DrawText(g, Title, titleFont, titleRect, Color.FromArgb(15, 23, 42),
                TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine |
                TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix);

            Rectangle descRect = new Rectangle((int)Math.Round(70 * s), (int)Math.Round(36 * s),
                this.Width - (int)Math.Round(86 * s), (int)Math.Round(40 * s));
            TextRenderer.DrawText(g, Description, descFont, descRect, Color.FromArgb(100, 116, 139),
                TextFormatFlags.Left | TextFormatFlags.Top | TextFormatFlags.WordBreak |
                TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix);

            if (!string.IsNullOrEmpty(BadgeText))
            {
                int badgeHeight = (int)Math.Round(18 * s);
                Rectangle badgeRect = new Rectangle((int)Math.Round(70 * s), (int)Math.Round(88 * s),
                    TextRenderer.MeasureText(BadgeText, badgeFont).Width + (int)Math.Round(12 * s), badgeHeight);
                WinOptVisuals.FillRounded(g, new RectangleF(badgeRect.X, badgeRect.Y, badgeRect.Width, badgeRect.Height), 8 * s, Color.FromArgb(18, AccentColor));
                TextRenderer.DrawText(g, BadgeText, badgeFont, badgeRect, AccentColor,
                    TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine);
            }

            WinOptVisuals.DrawIcon(g, "chevron", new RectangleF(this.Width - 23 * s, 17 * s, 12 * s, 12 * s),
                Color.FromArgb(110, AccentColor), 1.5f * s);
        }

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

        protected override void OnGotFocus(EventArgs e)
        {
            focused = true;
            Invalidate();
            base.OnGotFocus(e);
        }

        protected override void OnLostFocus(EventArgs e)
        {
            focused = false;
            Invalidate();
            base.OnLostFocus(e);
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Enter || e.KeyCode == Keys.Space)
            {
                OnClick(EventArgs.Empty);
                e.Handled = true;
                return;
            }
            base.OnKeyDown(e);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                if (titleFont != null) { titleFont.Dispose(); }
                if (descFont != null) { descFont.Dispose(); }
                if (badgeFont != null) { badgeFont.Dispose(); }
            }
            base.Dispose(disposing);
        }
    }

    public class WinOptNavItem : Control
    {
        private bool hover;
        private bool selected;

        public string IconKey { get; set; }
        public string Category { get; set; }
        public int Count { get; set; }
        public Color AccentColor { get; set; }
        public Color TextColor { get; set; }
        public Color MutedTextColor { get; set; }

        // v4 额外属性
        public Color ThemeAccent { get; set; }
        public bool IsActive
        {
            get { return selected; }
            set { selected = value; Invalidate(); }
        }

        public WinOptNavItem(Font baseFont)
        {
            IconKey = "dot";
            Category = string.Empty;
            Count = -1;
            AccentColor = Color.FromArgb(37, 99, 235);
            TextColor = Color.FromArgb(51, 65, 85);
            MutedTextColor = Color.FromArgb(148, 163, 184);
            base.Font = baseFont;
            this.Height = 42;
            this.Width = 208;
            this.Margin = new Padding(0, 0, 0, 3);
            this.Cursor = Cursors.Hand;
            this.TabStop = true;
            SetStyle(ControlStyles.UserPaint, true);
            SetStyle(ControlStyles.AllPaintingInWmPaint, true);
            SetStyle(ControlStyles.OptimizedDoubleBuffer, true);
            SetStyle(ControlStyles.SupportsTransparentBackColor, true);
            SetStyle(ControlStyles.Selectable, true);
            this.BackColor = Color.Transparent;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            float s = WinOptVisuals.DpiScale;
            if (s <= 0f) { s = 1f; }
            Color hoverFill = WinOptVisuals.UseSkin ? Color.FromArgb(24, WinOptVisuals.SkinSurfaceColor) : Color.FromArgb(248, 250, 252);
            Color fill = selected ? Color.FromArgb(24, AccentColor) : (hover ? hoverFill : Color.Transparent);
            if (fill.A > 0)
            {
                WinOptVisuals.FillRounded(g, new RectangleF(0, 0, this.Width - 1, this.Height - 1), 9 * s, fill);
            }
            if (selected)
            {
                WinOptVisuals.FillRounded(g, new RectangleF(0, 10 * s, 3 * s, this.Height - 20 * s), 1.5f * s, AccentColor);
            }

            Color iconColor = selected ? AccentColor : MutedTextColor;
            WinOptVisuals.DrawIcon(g, IconKey, new RectangleF(16 * s, 12 * s, 18 * s, 18 * s), iconColor, 1.5f * s);

            Rectangle textRect = new Rectangle((int)Math.Round(44 * s), 0, this.Width - (int)Math.Round(82 * s), this.Height);
            TextRenderer.DrawText(g, this.Text, this.Font, textRect,
                selected ? TextColor : MutedTextColor,
                TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine |
                TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix);

            if (Count >= 0)
            {
                Rectangle countRect = new Rectangle(this.Width - (int)Math.Round(40 * s), 0, (int)Math.Round(28 * s), this.Height);
                TextRenderer.DrawText(g, Count.ToString(), this.Font, countRect,
                    selected ? AccentColor : MutedTextColor,
                    TextFormatFlags.Right | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine);
            }
        }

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

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Enter || e.KeyCode == Keys.Space)
            {
                OnClick(EventArgs.Empty);
                e.Handled = true;
                return;
            }
            base.OnKeyDown(e);
        }
    }

    public class WinOptActionButton : Control
    {
        private bool hover;
        private bool active;

        public string IconKey { get; set; }
        public string ButtonText { get; set; }
        public Color FillColor { get; set; }
        public Color HoverColor { get; set; }
        public Color TextColor { get; set; }
        public Color BorderColor { get; set; }
        public float CornerRadius { get; set; }
        public float IconSize { get; set; }
        public float IconStroke { get; set; }

        public bool IsActive
        {
            get { return active; }
            set { active = value; Invalidate(); }
        }

        public WinOptActionButton(Font baseFont)
        {
            IconKey = "dot";
            ButtonText = string.Empty;
            FillColor = Color.Transparent;
            HoverColor = Color.FromArgb(18, 255, 255, 255);
            TextColor = Color.White;
            BorderColor = Color.Transparent;
            CornerRadius = 8;
            IconSize = 16;
            IconStroke = 1.6f;
            base.Font = baseFont;
            this.Cursor = Cursors.Hand;
            this.TabStop = true;
            SetStyle(ControlStyles.UserPaint, true);
            SetStyle(ControlStyles.AllPaintingInWmPaint, true);
            SetStyle(ControlStyles.OptimizedDoubleBuffer, true);
            SetStyle(ControlStyles.SupportsTransparentBackColor, true);
            SetStyle(ControlStyles.Selectable, true);
            this.BackColor = Color.Transparent;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;

            float s = WinOptVisuals.DpiScale;
            if (s <= 0f) { s = 1f; }
            float radius = CornerRadius * s;
            float iconSize = IconSize * s;

            Color fill = FillColor;
            if (hover && HoverColor.A > 0) { fill = HoverColor; }
            if (active) { fill = Color.FromArgb(42, 255, 255, 255); }
            if (fill.A > 0)
            {
                WinOptVisuals.FillRounded(g, new RectangleF(0, 0, this.Width, this.Height), radius, fill);
            }
            if (BorderColor.A > 0)
            {
                WinOptVisuals.DrawRounded(g, new RectangleF(0.5f * s, 0.5f * s, this.Width - s, this.Height - s), radius, BorderColor, 1f * s);
            }

            bool hasText = !string.IsNullOrEmpty(ButtonText);
            if (hasText)
            {
                float iconX = 13 * s;
                float iconY = (this.Height - iconSize) / 2f;
                WinOptVisuals.DrawIcon(g, IconKey, new RectangleF(iconX, iconY, iconSize, iconSize), TextColor, IconStroke * s);
                Rectangle textRect = new Rectangle((int)(iconX + iconSize + 8 * s), 0, this.Width - (int)(iconX + iconSize + 16 * s), this.Height);
                TextRenderer.DrawText(g, ButtonText, this.Font, textRect, TextColor,
                    TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine |
                    TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix);
            }
            else
            {
                float x = (this.Width - iconSize) / 2f;
                float y = (this.Height - iconSize) / 2f;
                WinOptVisuals.DrawIcon(g, IconKey, new RectangleF(x, y, iconSize, iconSize), TextColor, IconStroke * s);
            }
        }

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

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Enter || e.KeyCode == Keys.Space)
            {
                OnClick(EventArgs.Empty);
                e.Handled = true;
                return;
            }
            base.OnKeyDown(e);
        }
    }

    public class WinOptInfoCard : Control
    {
        private class InfoRow
        {
            public string Key;
            public string Value;
        }

        private InfoRow[] rows;
        private int rowCount;
        private Font titleFont;
        private Font keyFont;
        private Font valueFont;

        public string Title { get; set; }
        public string IconKey { get; set; }
        public Color AccentColor { get; set; }

        // Theme aware colors (dark mode support)
        public Color FillColor { get; set; }
        public Color BorderColor { get; set; }
        public Color TitleColor { get; set; }
        public Color KeyColor { get; set; }
        public Color ValueColor { get; set; }
        public Color DividerColor { get; set; }

        public WinOptInfoCard(Font baseFont)
        {
            Title = string.Empty;
            IconKey = "info";
            AccentColor = Color.FromArgb(37, 99, 235);
            FillColor = Color.White;
            BorderColor = Color.FromArgb(226, 232, 240);
            TitleColor = Color.FromArgb(15, 23, 42);
            KeyColor = Color.FromArgb(100, 116, 139);
            ValueColor = Color.FromArgb(30, 41, 59);
            DividerColor = Color.FromArgb(241, 245, 249);
            rows = new InfoRow[0];
            rowCount = 0;
            base.Font = baseFont;
            titleFont = new Font(baseFont.FontFamily, 9.5f, FontStyle.Bold);
            keyFont = new Font(baseFont.FontFamily, 8.0f, FontStyle.Regular);
            valueFont = new Font(baseFont.FontFamily, 8.0f, FontStyle.Regular);
            this.Cursor = Cursors.Default;
            SetStyle(ControlStyles.UserPaint, true);
            SetStyle(ControlStyles.AllPaintingInWmPaint, true);
            SetStyle(ControlStyles.OptimizedDoubleBuffer, true);
            SetStyle(ControlStyles.SupportsTransparentBackColor, true);
            this.BackColor = Color.Transparent;
        }

        public void AddRow(string key, string value)
        {
            InfoRow row = new InfoRow();
            row.Key = string.IsNullOrEmpty(key) ? "-" : key;
            row.Value = string.IsNullOrEmpty(value) ? "-" : value;
            Array.Resize(ref rows, rowCount + 1);
            rows[rowCount] = row;
            rowCount++;
            Invalidate();
        }

        public int GetPreferredHeight(int width)
        {
            float s = WinOptVisuals.DpiScale;
            if (s <= 0f) { s = 1f; }
            int keyWidth = (int)Math.Round(86 * s);
            int valueWidth = Math.Max((int)Math.Round(80 * s), width - (int)Math.Round(28 * s) - keyWidth - (int)Math.Round(8 * s));
            int height = (int)Math.Round(50 * s);
            for (int i = 0; i < rowCount; i++)
            {
                Size size = TextRenderer.MeasureText(rows[i].Value, valueFont, new Size(valueWidth, 10000),
                    TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix);
                height += Math.Max((int)Math.Round(22 * s), size.Height + (int)Math.Round(3 * s)) + (int)Math.Round(6 * s);
            }
            return height + (int)Math.Round(10 * s);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;

            float s = WinOptVisuals.DpiScale;
            if (s <= 0f) { s = 1f; }

            WinOptVisuals.FillRounded(g, new RectangleF(0, 0, this.Width - 1, this.Height - 2), 12 * s, FillColor);
            WinOptVisuals.DrawRounded(g, new RectangleF(0.5f * s, 0.5f * s, this.Width - 2 * s, this.Height - 3 * s), 12 * s, BorderColor, 1f * s);

            WinOptVisuals.FillRounded(g, new RectangleF(14 * s, 13 * s, 26 * s, 26 * s), 8 * s, Color.FromArgb(20, AccentColor));
            WinOptVisuals.DrawIcon(g, IconKey, new RectangleF(20 * s, 19 * s, 14 * s, 14 * s), AccentColor, 1.4f * s);
            Rectangle titleRect = new Rectangle((int)Math.Round(48 * s), (int)Math.Round(12 * s), this.Width - (int)Math.Round(62 * s), (int)Math.Round(28 * s));
            TextRenderer.DrawText(g, Title, titleFont, titleRect, TitleColor,
                TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.SingleLine |
                TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix);

            using (Pen divider = new Pen(DividerColor, 1 * s))
            {
                g.DrawLine(divider, 14 * s, 46 * s, this.Width - 14 * s, 46 * s);
            }

            int keyWidth = (int)Math.Round(86 * s);
            int valueWidth = Math.Max((int)Math.Round(80 * s), this.Width - (int)Math.Round(28 * s) - keyWidth - (int)Math.Round(8 * s));
            int y = (int)Math.Round(54 * s);
            for (int i = 0; i < rowCount; i++)
            {
                Size valueSize = TextRenderer.MeasureText(rows[i].Value, valueFont, new Size(valueWidth, 10000),
                    TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix);
                int rowHeight = Math.Max((int)Math.Round(22 * s), valueSize.Height + (int)Math.Round(3 * s));
                Rectangle keyRect = new Rectangle((int)Math.Round(14 * s), y, keyWidth, rowHeight);
                Rectangle valueRect = new Rectangle((int)Math.Round(14 * s) + keyWidth + (int)Math.Round(4 * s), y, valueWidth, rowHeight);
                TextRenderer.DrawText(g, rows[i].Key, keyFont, keyRect, KeyColor,
                    TextFormatFlags.Left | TextFormatFlags.Top | TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix);
                TextRenderer.DrawText(g, rows[i].Value, valueFont, valueRect, ValueColor,
                    TextFormatFlags.Left | TextFormatFlags.Top | TextFormatFlags.WordBreak | TextFormatFlags.NoPrefix);
                y += rowHeight + (int)Math.Round(6 * s);
            }

            if (rowCount == 0)
            {
                Rectangle emptyRect = new Rectangle((int)Math.Round(14 * s), (int)Math.Round(56 * s), this.Width - (int)Math.Round(28 * s), (int)Math.Round(24 * s));
                TextRenderer.DrawText(g, "-", valueFont, emptyRect, Color.FromArgb(148, 163, 184),
                    TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPrefix);
            }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                if (titleFont != null) { titleFont.Dispose(); }
                if (keyFont != null) { keyFont.Dispose(); }
                if (valueFont != null) { valueFont.Dispose(); }
            }
            base.Dispose(disposing);
        }
    }
}
