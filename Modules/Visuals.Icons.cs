using System;
using System.Drawing;
using System.Drawing.Drawing2D;

namespace WinOpt.Visuals
{
    public static partial class WinOptVisuals
    {
        private static void RP(Graphics g, Pen pen, float x, float y, float w, float h, float radius)
        {
            using (GraphicsPath path = RoundedRect(new RectangleF(x, y, w, h), radius))
            {
                g.DrawPath(pen, path);
            }
        }

        private static void FP(Graphics g, SolidBrush brush, float x, float y, float w, float h, float radius)
        {
            using (GraphicsPath path = RoundedRect(new RectangleF(x, y, w, h), radius))
            {
                g.FillPath(brush, path);
            }
        }

        public static void DrawIcon(Graphics g, string key, RectangleF bounds, Color color, float stroke)
        {
            if (string.IsNullOrEmpty(key)) { key = "dot"; }
            SmoothingMode oldSmoothing = g.SmoothingMode;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            float s = Math.Min(bounds.Width, bounds.Height);
            float x = bounds.X + (bounds.Width - s) / 2f;
            float y = bounds.Y + (bounds.Height - s) / 2f;
            float w = s;
            float h = s;

            using (Pen pen = new Pen(color, stroke))
            using (SolidBrush soft = new SolidBrush(Color.FromArgb(45, color)))
            using (SolidBrush solid = new SolidBrush(color))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Round;
                pen.LineJoin = LineJoin.Round;

                switch (key)
                {
                    case "grid":
                        {
                            float cell = w * 0.31f;
                            float gap = w * 0.12f;
                            float left = x + (w - cell * 2 - gap) / 2f;
                            float top = y + (h - cell * 2 - gap) / 2f;
                            RP(g, pen, left, top, cell, cell, w * 0.06f);
                            RP(g, pen, left + cell + gap, top, cell, cell, w * 0.06f);
                            RP(g, pen, left, top + cell + gap, cell, cell, w * 0.06f);
                            RP(g, pen, left + cell + gap, top + cell + gap, cell, cell, w * 0.06f);
                        }
                        break;

                    case "monitor":
                    case "display":
                        RP(g, pen, x + w * 0.10f, y + h * 0.14f, w * 0.80f, h * 0.54f, w * 0.08f);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.68f, x + w * 0.50f, y + h * 0.82f);
                        g.DrawLine(pen, x + w * 0.32f, y + h * 0.83f, x + w * 0.68f, y + h * 0.83f);
                        if (key == "display")
                        {
                            g.DrawLine(pen, x + w * 0.22f, y + h * 0.50f, x + w * 0.78f, y + h * 0.50f);
                        }
                        break;

                    case "device":
                        RP(g, pen, x + w * 0.14f, y + h * 0.20f, w * 0.72f, h * 0.45f, w * 0.06f);
                        g.DrawLine(pen, x + w * 0.08f, y + h * 0.79f, x + w * 0.92f, y + h * 0.79f);
                        g.DrawLine(pen, x + w * 0.20f, y + h * 0.72f, x + w * 0.80f, y + h * 0.72f);
                        break;

                    case "disk":
                        {
                            float dx = x + w * 0.18f;
                            float dy = y + h * 0.16f;
                            float dw = w * 0.64f;
                            float dh = h * 0.24f;
                            g.DrawEllipse(pen, dx, dy, dw, dh);
                            g.DrawLine(pen, dx, dy + dh / 2f, dx, y + h * 0.66f);
                            g.DrawLine(pen, dx + dw, dy + dh / 2f, dx + dw, y + h * 0.66f);
                            g.DrawArc(pen, dx, y + h * 0.54f, dw, dh, 0, 180);
                            g.DrawArc(pen, dx, y + h * 0.66f, dw, dh, 0, 180);
                        }
                        break;

                    case "service":
                    case "sliders":
                        for (int i = 0; i < 3; i++)
                        {
                            float ly = y + h * (0.26f + i * 0.24f);
                            g.DrawLine(pen, x + w * 0.15f, ly, x + w * 0.85f, ly);
                            float knob = x + w * (i == 1 ? 0.68f : 0.36f);
                            g.FillEllipse(solid, knob - w * 0.075f, ly - w * 0.075f, w * 0.15f, w * 0.15f);
                        }
                        break;

                    case "log":
                        g.DrawLines(pen, new PointF[]
                        {
                            new PointF(x + w * 0.24f, y + h * 0.12f),
                            new PointF(x + w * 0.68f, y + h * 0.12f),
                            new PointF(x + w * 0.82f, y + h * 0.28f),
                            new PointF(x + w * 0.82f, y + h * 0.88f),
                            new PointF(x + w * 0.24f, y + h * 0.88f),
                            new PointF(x + w * 0.24f, y + h * 0.12f)
                        });
                        g.DrawLine(pen, x + w * 0.67f, y + h * 0.13f, x + w * 0.67f, y + h * 0.29f);
                        g.DrawLine(pen, x + w * 0.67f, y + h * 0.29f, x + w * 0.81f, y + h * 0.29f);
                        g.DrawLine(pen, x + w * 0.34f, y + h * 0.42f, x + w * 0.72f, y + h * 0.42f);
                        g.DrawLine(pen, x + w * 0.34f, y + h * 0.56f, x + w * 0.72f, y + h * 0.56f);
                        g.DrawLine(pen, x + w * 0.34f, y + h * 0.70f, x + w * 0.60f, y + h * 0.70f);
                        break;

                    case "chart":
                        g.DrawLine(pen, x + w * 0.14f, y + h * 0.84f, x + w * 0.88f, y + h * 0.84f);
                        g.DrawLine(pen, x + w * 0.20f, y + h * 0.66f, x + w * 0.20f, y + h * 0.78f);
                        g.DrawLine(pen, x + w * 0.40f, y + h * 0.46f, x + w * 0.40f, y + h * 0.78f);
                        g.DrawLine(pen, x + w * 0.60f, y + h * 0.56f, x + w * 0.60f, y + h * 0.78f);
                        g.DrawLine(pen, x + w * 0.80f, y + h * 0.24f, x + w * 0.80f, y + h * 0.78f);
                        break;

                    case "activity":
                        g.DrawLines(pen, new PointF[]
                        {
                            new PointF(x + w * 0.10f, y + h * 0.55f),
                            new PointF(x + w * 0.27f, y + h * 0.55f),
                            new PointF(x + w * 0.38f, y + h * 0.28f),
                            new PointF(x + w * 0.51f, y + h * 0.76f),
                            new PointF(x + w * 0.63f, y + h * 0.42f),
                            new PointF(x + w * 0.72f, y + h * 0.55f),
                            new PointF(x + w * 0.90f, y + h * 0.55f)
                        });
                        break;

                    case "info":
                        g.DrawEllipse(pen, x + w * 0.13f, y + h * 0.13f, w * 0.74f, h * 0.74f);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.45f, x + w * 0.50f, y + h * 0.70f);
                        g.FillEllipse(solid, x + w * 0.47f, y + h * 0.28f, w * 0.06f, h * 0.06f);
                        break;

                    case "registry":
                        RP(g, pen, x + w * 0.34f, y + h * 0.12f, w * 0.30f, h * 0.22f, w * 0.04f);
                        RP(g, pen, x + w * 0.10f, y + h * 0.64f, w * 0.30f, h * 0.22f, w * 0.04f);
                        RP(g, pen, x + w * 0.58f, y + h * 0.64f, w * 0.30f, h * 0.22f, w * 0.04f);
                        g.DrawLine(pen, x + w * 0.49f, y + h * 0.34f, x + w * 0.49f, y + h * 0.49f);
                        g.DrawLine(pen, x + w * 0.25f, y + h * 0.64f, x + w * 0.25f, y + h * 0.49f);
                        g.DrawLine(pen, x + w * 0.73f, y + h * 0.64f, x + w * 0.73f, y + h * 0.49f);
                        g.DrawLine(pen, x + w * 0.25f, y + h * 0.49f, x + w * 0.73f, y + h * 0.49f);
                        break;

                    case "terminal":
                        RP(g, pen, x + w * 0.10f, y + h * 0.16f, w * 0.80f, h * 0.68f, w * 0.08f);
                        g.DrawLine(pen, x + w * 0.27f, y + h * 0.39f, x + w * 0.39f, y + h * 0.49f);
                        g.DrawLine(pen, x + w * 0.39f, y + h * 0.49f, x + w * 0.27f, y + h * 0.59f);
                        g.DrawLine(pen, x + w * 0.48f, y + h * 0.61f, x + w * 0.69f, y + h * 0.61f);
                        break;

                    case "network":
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.38f, x + w * 0.24f, y + h * 0.70f);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.38f, x + w * 0.76f, y + h * 0.70f);
                        g.DrawEllipse(pen, x + w * 0.37f, y + h * 0.16f, w * 0.26f, h * 0.26f);
                        g.DrawEllipse(pen, x + w * 0.08f, y + h * 0.62f, w * 0.28f, h * 0.28f);
                        g.DrawEllipse(pen, x + w * 0.64f, y + h * 0.62f, w * 0.28f, h * 0.28f);
                        break;

                    case "power":
                        g.DrawArc(pen, x + w * 0.16f, y + h * 0.16f, w * 0.68f, h * 0.68f, -45, 270);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.10f, x + w * 0.50f, y + h * 0.45f);
                        break;

                    case "clean":
                        g.DrawLine(pen, x + w * 0.20f, y + h * 0.80f, x + w * 0.58f, y + h * 0.42f);
                        g.DrawLine(pen, x + w * 0.56f, y + h * 0.44f, x + w * 0.74f, y + h * 0.26f);
                        g.DrawLine(pen, x + w * 0.66f, y + h * 0.18f, x + w * 0.82f, y + h * 0.34f);
                        g.DrawLine(pen, x + w * 0.32f, y + h * 0.22f, x + w * 0.32f, y + h * 0.36f);
                        g.DrawLine(pen, x + w * 0.25f, y + h * 0.29f, x + w * 0.39f, y + h * 0.29f);
                        break;

                    case "boot":
                    case "refresh":
                    case "restore":
                        g.DrawArc(pen, x + w * 0.16f, y + h * 0.16f, w * 0.68f, h * 0.68f, 35, 280);
                        g.DrawLine(pen, x + w * 0.69f, y + h * 0.17f, x + w * 0.83f, y + h * 0.19f);
                        g.DrawLine(pen, x + w * 0.83f, y + h * 0.19f, x + w * 0.79f, y + h * 0.33f);
                        break;

                    case "version":
                        g.DrawLines(pen, new PointF[]
                        {
                            new PointF(x + w * 0.14f, y + h * 0.34f),
                            new PointF(x + w * 0.34f, y + h * 0.14f),
                            new PointF(x + w * 0.86f, y + h * 0.14f),
                            new PointF(x + w * 0.86f, y + h * 0.66f),
                            new PointF(x + w * 0.66f, y + h * 0.86f),
                            new PointF(x + w * 0.14f, y + h * 0.86f),
                            new PointF(x + w * 0.14f, y + h * 0.34f)
                        });
                        g.FillEllipse(solid, x + w * 0.28f, y + h * 0.28f, w * 0.08f, h * 0.08f);
                        break;

                    case "keyboard":
                        RP(g, pen, x + w * 0.08f, y + h * 0.24f, w * 0.84f, h * 0.52f, w * 0.07f);
                        g.DrawLine(pen, x + w * 0.20f, y + h * 0.64f, x + w * 0.80f, y + h * 0.64f);
                        for (int i = 0; i < 4; i++)
                        {
                            g.FillEllipse(solid, x + w * (0.22f + i * 0.16f), y + h * 0.38f, w * 0.06f, h * 0.06f);
                        }
                        break;

                    case "char":
                        g.DrawLine(pen, x + w * 0.20f, y + h * 0.82f, x + w * 0.50f, y + h * 0.16f);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.16f, x + w * 0.80f, y + h * 0.82f);
                        g.DrawLine(pen, x + w * 0.31f, y + h * 0.58f, x + w * 0.69f, y + h * 0.58f);
                        break;

                    case "key":
                        g.DrawEllipse(pen, x + w * 0.10f, y + h * 0.34f, w * 0.34f, h * 0.34f);
                        g.DrawLine(pen, x + w * 0.42f, y + h * 0.51f, x + w * 0.86f, y + h * 0.51f);
                        g.DrawLine(pen, x + w * 0.66f, y + h * 0.51f, x + w * 0.66f, y + h * 0.66f);
                        g.DrawLine(pen, x + w * 0.79f, y + h * 0.51f, x + w * 0.79f, y + h * 0.63f);
                        break;

                    case "globe":
                        g.DrawEllipse(pen, x + w * 0.12f, y + h * 0.12f, w * 0.76f, h * 0.76f);
                        g.DrawEllipse(pen, x + w * 0.34f, y + h * 0.12f, w * 0.32f, h * 0.76f);
                        g.DrawLine(pen, x + w * 0.12f, y + h * 0.50f, x + w * 0.88f, y + h * 0.50f);
                        break;

                    case "download":
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.12f, x + w * 0.50f, y + h * 0.60f);
                        g.DrawLine(pen, x + w * 0.30f, y + h * 0.42f, x + w * 0.50f, y + h * 0.62f);
                        g.DrawLine(pen, x + w * 0.70f, y + h * 0.42f, x + w * 0.50f, y + h * 0.62f);
                        g.DrawLine(pen, x + w * 0.18f, y + h * 0.72f, x + w * 0.18f, y + h * 0.84f);
                        g.DrawLine(pen, x + w * 0.18f, y + h * 0.84f, x + w * 0.82f, y + h * 0.84f);
                        g.DrawLine(pen, x + w * 0.82f, y + h * 0.84f, x + w * 0.82f, y + h * 0.72f);
                        break;

                    case "pause":
                        FP(g, solid, x + w * 0.27f, y + h * 0.20f, w * 0.15f, h * 0.60f, w * 0.03f);
                        FP(g, solid, x + w * 0.58f, y + h * 0.20f, w * 0.15f, h * 0.60f, w * 0.03f);
                        break;

                    case "status":
                        g.DrawLine(pen, x + w * 0.16f, y + h * 0.28f, x + w * 0.46f, y + h * 0.28f);
                        g.DrawLine(pen, x + w * 0.16f, y + h * 0.50f, x + w * 0.46f, y + h * 0.50f);
                        g.DrawLine(pen, x + w * 0.16f, y + h * 0.72f, x + w * 0.38f, y + h * 0.72f);
                        g.DrawLine(pen, x + w * 0.56f, y + h * 0.70f, x + w * 0.68f, y + h * 0.82f);
                        g.DrawLine(pen, x + w * 0.68f, y + h * 0.82f, x + w * 0.88f, y + h * 0.40f);
                        break;

                    case "settings":
                        {
                            float cx = x + w * 0.50f;
                            float cy = y + h * 0.50f;
                            for (int i = 0; i < 8; i++)
                            {
                                double a = Math.PI * 2 * i / 8.0;
                                float inner = w * 0.27f;
                                float outer = w * 0.41f;
                                g.DrawLine(pen,
                                    cx + (float)Math.Cos(a) * inner,
                                    cy + (float)Math.Sin(a) * inner,
                                    cx + (float)Math.Cos(a) * outer,
                                    cy + (float)Math.Sin(a) * outer);
                            }
                            g.DrawEllipse(pen, cx - w * 0.27f, cy - h * 0.27f, w * 0.54f, h * 0.54f);
                            g.FillEllipse(solid, cx - w * 0.06f, cy - h * 0.06f, w * 0.12f, h * 0.12f);
                        }
                        break;

                    case "developer":
                        g.DrawLine(pen, x + w * 0.36f, y + h * 0.28f, x + w * 0.18f, y + h * 0.50f);
                        g.DrawLine(pen, x + w * 0.18f, y + h * 0.50f, x + w * 0.36f, y + h * 0.72f);
                        g.DrawLine(pen, x + w * 0.64f, y + h * 0.28f, x + w * 0.82f, y + h * 0.50f);
                        g.DrawLine(pen, x + w * 0.82f, y + h * 0.50f, x + w * 0.64f, y + h * 0.72f);
                        g.DrawLine(pen, x + w * 0.56f, y + h * 0.20f, x + w * 0.44f, y + h * 0.80f);
                        break;

                    case "extension":
                        RP(g, pen, x + w * 0.12f, y + h * 0.12f, w * 0.34f, h * 0.34f, w * 0.06f);
                        RP(g, pen, x + w * 0.54f, y + h * 0.12f, w * 0.34f, h * 0.34f, w * 0.06f);
                        RP(g, pen, x + w * 0.12f, y + h * 0.54f, w * 0.34f, h * 0.34f, w * 0.06f);
                        g.DrawLine(pen, x + w * 0.66f, y + h * 0.58f, x + w * 0.66f, y + h * 0.84f);
                        g.DrawLine(pen, x + w * 0.54f, y + h * 0.71f, x + w * 0.80f, y + h * 0.71f);
                        break;

                    case "hidden":
                        {
                            using (GraphicsPath eye = new GraphicsPath())
                            {
                                eye.AddBezier(x + w * 0.08f, y + h * 0.50f, x + w * 0.28f, y + h * 0.20f, x + w * 0.72f, y + h * 0.20f, x + w * 0.92f, y + h * 0.50f);
                                eye.AddBezier(x + w * 0.92f, y + h * 0.50f, x + w * 0.72f, y + h * 0.80f, x + w * 0.28f, y + h * 0.80f, x + w * 0.08f, y + h * 0.50f);
                                g.DrawPath(pen, eye);
                            }
                            g.DrawEllipse(pen, x + w * 0.39f, y + h * 0.39f, w * 0.22f, h * 0.22f);
                        }
                        break;

                    case "camera":
                        RP(g, pen, x + w * 0.08f, y + h * 0.28f, w * 0.84f, h * 0.54f, w * 0.08f);
                        g.DrawLine(pen, x + w * 0.30f, y + h * 0.28f, x + w * 0.37f, y + h * 0.16f);
                        g.DrawLine(pen, x + w * 0.37f, y + h * 0.16f, x + w * 0.63f, y + h * 0.16f);
                        g.DrawLine(pen, x + w * 0.63f, y + h * 0.16f, x + w * 0.70f, y + h * 0.28f);
                        g.DrawEllipse(pen, x + w * 0.35f, y + h * 0.38f, w * 0.30f, h * 0.30f);
                        break;

                    case "mic":
                        RP(g, pen, x + w * 0.36f, y + h * 0.10f, w * 0.28f, h * 0.50f, w * 0.14f);
                        g.DrawArc(pen, x + w * 0.24f, y + h * 0.34f, w * 0.52f, h * 0.44f, 0, 180);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.78f, x + w * 0.50f, y + h * 0.90f);
                        g.DrawLine(pen, x + w * 0.34f, y + h * 0.90f, x + w * 0.66f, y + h * 0.90f);
                        break;

                    case "location":
                        {
                            using (GraphicsPath pin = new GraphicsPath())
                            {
                                pin.AddBezier(x + w * 0.50f, y + h * 0.90f, x + w * 0.20f, y + h * 0.62f, x + w * 0.18f, y + h * 0.36f, x + w * 0.50f, y + h * 0.14f);
                                pin.AddBezier(x + w * 0.50f, y + h * 0.14f, x + w * 0.82f, y + h * 0.36f, x + w * 0.80f, y + h * 0.62f, x + w * 0.50f, y + h * 0.90f);
                                g.DrawPath(pen, pin);
                            }
                            g.DrawEllipse(pen, x + w * 0.38f, y + h * 0.34f, w * 0.24f, h * 0.24f);
                        }
                        break;

                    case "shield":
                    case "shieldcheck":
                        g.DrawLines(pen, new PointF[]
                        {
                            new PointF(x + w * 0.50f, y + h * 0.10f),
                            new PointF(x + w * 0.84f, y + h * 0.24f),
                            new PointF(x + w * 0.80f, y + h * 0.58f),
                            new PointF(x + w * 0.50f, y + h * 0.90f),
                            new PointF(x + w * 0.20f, y + h * 0.58f),
                            new PointF(x + w * 0.16f, y + h * 0.24f),
                            new PointF(x + w * 0.50f, y + h * 0.10f)
                        });
                        if (key == "shieldcheck" || key == "shield")
                        {
                            g.DrawLine(pen, x + w * 0.32f, y + h * 0.51f, x + w * 0.46f, y + h * 0.65f);
                            g.DrawLine(pen, x + w * 0.46f, y + h * 0.65f, x + w * 0.69f, y + h * 0.38f);
                        }
                        break;

                    case "lock":
                        RP(g, pen, x + w * 0.20f, y + h * 0.44f, w * 0.60f, h * 0.42f, w * 0.08f);
                        g.DrawArc(pen, x + w * 0.32f, y + h * 0.12f, w * 0.36f, h * 0.46f, 180, 180);
                        g.FillEllipse(solid, x + w * 0.47f, y + h * 0.60f, w * 0.06f, h * 0.12f);
                        break;

                    case "folder":
                        g.DrawLines(pen, new PointF[]
                        {
                            new PointF(x + w * 0.10f, y + h * 0.30f),
                            new PointF(x + w * 0.42f, y + h * 0.30f),
                            new PointF(x + w * 0.50f, y + h * 0.40f),
                            new PointF(x + w * 0.88f, y + h * 0.40f),
                            new PointF(x + w * 0.88f, y + h * 0.82f),
                            new PointF(x + w * 0.10f, y + h * 0.82f),
                            new PointF(x + w * 0.10f, y + h * 0.30f)
                        });
                        break;

                    case "link":
                        {
                            GraphicsState state = g.Save();
                            g.TranslateTransform(x + w * 0.50f, y + h * 0.50f);
                            g.RotateTransform(-45);
                            RP(g, pen, -w * 0.38f, -h * 0.14f, w * 0.44f, h * 0.28f, h * 0.14f);
                            RP(g, pen, -w * 0.06f, -h * 0.14f, w * 0.44f, h * 0.28f, h * 0.14f);
                            g.Restore(state);
                        }
                        break;

                    case "windows":
                        g.DrawRectangle(pen, x + w * 0.14f, y + h * 0.16f, w * 0.30f, h * 0.30f);
                        g.DrawRectangle(pen, x + w * 0.56f, y + h * 0.16f, w * 0.30f, h * 0.30f);
                        g.DrawRectangle(pen, x + w * 0.14f, y + h * 0.56f, w * 0.30f, h * 0.30f);
                        g.DrawRectangle(pen, x + w * 0.56f, y + h * 0.56f, w * 0.30f, h * 0.30f);
                        break;

                    case "office":
                        g.DrawEllipse(pen, x + w * 0.18f, y + h * 0.18f, w * 0.64f, h * 0.64f);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.18f, x + w * 0.50f, y + h * 0.82f);
                        g.DrawLine(pen, x + w * 0.28f, y + h * 0.30f, x + w * 0.72f, y + h * 0.30f);
                        break;

                    case "tool":
                        g.DrawLine(pen, x + w * 0.24f, y + h * 0.76f, x + w * 0.66f, y + h * 0.34f);
                        g.DrawEllipse(pen, x + w * 0.58f, y + h * 0.12f, w * 0.26f, h * 0.26f);
                        g.DrawLine(pen, x + w * 0.18f, y + h * 0.70f, x + w * 0.30f, y + h * 0.82f);
                        break;

                    case "search":
                        g.DrawEllipse(pen, x + w * 0.16f, y + h * 0.16f, w * 0.52f, h * 0.52f);
                        g.DrawLine(pen, x + w * 0.62f, y + h * 0.62f, x + w * 0.86f, y + h * 0.86f);
                        break;

                    case "plus":
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.20f, x + w * 0.50f, y + h * 0.80f);
                        g.DrawLine(pen, x + w * 0.20f, y + h * 0.50f, x + w * 0.80f, y + h * 0.50f);
                        break;

                    case "chevron":
                        g.DrawLine(pen, x + w * 0.38f, y + h * 0.26f, x + w * 0.62f, y + h * 0.50f);
                        g.DrawLine(pen, x + w * 0.62f, y + h * 0.50f, x + w * 0.38f, y + h * 0.74f);
                        break;

                    case "hardware":
                    case "cpu":
                        RP(g, pen, x + w * 0.22f, y + h * 0.22f, w * 0.56f, h * 0.56f, w * 0.06f);
                        g.DrawRectangle(pen, x + w * 0.38f, y + h * 0.38f, w * 0.24f, h * 0.24f);
                        for (int i = 0; i < 3; i++)
                        {
                            float p = x + w * (0.32f + i * 0.18f);
                            g.DrawLine(pen, p, y + h * 0.10f, p, y + h * 0.22f);
                            g.DrawLine(pen, p, y + h * 0.78f, p, y + h * 0.90f);
                            float q = y + h * (0.32f + i * 0.18f);
                            g.DrawLine(pen, x + w * 0.10f, q, x + w * 0.22f, q);
                            g.DrawLine(pen, x + w * 0.78f, q, x + w * 0.90f, q);
                        }
                        break;

                    case "usb":
                        RP(g, pen, x + w * 0.30f, y + h * 0.34f, w * 0.40f, h * 0.54f, w * 0.06f);
                        RP(g, pen, x + w * 0.38f, y + h * 0.10f, w * 0.24f, h * 0.24f, w * 0.04f);
                        g.DrawLine(pen, x + w * 0.44f, y + h * 0.10f, x + w * 0.44f, y + h * 0.20f);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.10f, x + w * 0.50f, y + h * 0.20f);
                        g.DrawLine(pen, x + w * 0.56f, y + h * 0.10f, x + w * 0.56f, y + h * 0.20f);
                        g.FillEllipse(solid, x + w * 0.46f, y + h * 0.54f, w * 0.08f, h * 0.08f);
                        break;

                    case "board":
                        RP(g, pen, x + w * 0.14f, y + h * 0.16f, w * 0.72f, h * 0.68f, w * 0.05f);
                        g.DrawLine(pen, x + w * 0.28f, y + h * 0.32f, x + w * 0.56f, y + h * 0.32f);
                        g.DrawLine(pen, x + w * 0.28f, y + h * 0.48f, x + w * 0.72f, y + h * 0.48f);
                        g.DrawLine(pen, x + w * 0.28f, y + h * 0.64f, x + w * 0.52f, y + h * 0.64f);
                        g.FillEllipse(solid, x + w * 0.60f, y + h * 0.26f, w * 0.08f, h * 0.08f);
                        g.FillEllipse(solid, x + w * 0.60f, y + h * 0.58f, w * 0.08f, h * 0.08f);
                        break;

                    case "memory":
                        RP(g, pen, x + w * 0.12f, y + h * 0.32f, w * 0.76f, h * 0.36f, w * 0.05f);
                        for (int i = 0; i < 5; i++)
                        {
                            float px = x + w * (0.22f + i * 0.13f);
                            g.DrawLine(pen, px, y + h * 0.68f, px, y + h * 0.80f);
                        }
                        g.DrawLine(pen, x + w * 0.25f, y + h * 0.43f, x + w * 0.75f, y + h * 0.43f);
                        break;

                    case "gpu":
                        RP(g, pen, x + w * 0.10f, y + h * 0.26f, w * 0.80f, h * 0.48f, w * 0.06f);
                        g.DrawEllipse(pen, x + w * 0.30f, y + h * 0.34f, w * 0.28f, h * 0.28f);
                        g.DrawEllipse(pen, x + w * 0.39f, y + h * 0.43f, w * 0.10f, h * 0.10f);
                        g.DrawLine(pen, x + w * 0.66f, y + h * 0.38f, x + w * 0.80f, y + h * 0.38f);
                        g.DrawLine(pen, x + w * 0.66f, y + h * 0.50f, x + w * 0.80f, y + h * 0.50f);
                        g.DrawLine(pen, x + w * 0.66f, y + h * 0.62f, x + w * 0.80f, y + h * 0.62f);
                        break;

                    case "battery":
                        RP(g, pen, x + w * 0.12f, y + h * 0.30f, w * 0.70f, h * 0.40f, w * 0.06f);
                        g.DrawLine(pen, x + w * 0.82f, y + h * 0.42f, x + w * 0.90f, y + h * 0.42f);
                        g.DrawLine(pen, x + w * 0.90f, y + h * 0.42f, x + w * 0.90f, y + h * 0.58f);
                        g.DrawLine(pen, x + w * 0.90f, y + h * 0.58f, x + w * 0.82f, y + h * 0.58f);
                        g.DrawLine(pen, x + w * 0.26f, y + h * 0.50f, x + w * 0.54f, y + h * 0.50f);
                        break;

                    case "clock":
                        g.DrawEllipse(pen, x + w * 0.14f, y + h * 0.14f, w * 0.72f, h * 0.72f);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.30f, x + w * 0.50f, y + h * 0.52f);
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.52f, x + w * 0.66f, y + h * 0.62f);
                        break;

                    case "user":
                        g.DrawEllipse(pen, x + w * 0.36f, y + h * 0.14f, w * 0.28f, h * 0.28f);
                        g.DrawArc(pen, x + w * 0.18f, y + h * 0.52f, w * 0.64f, h * 0.42f, 180, 180);
                        break;

                    case "copy":
                        RP(g, pen, x + w * 0.30f, y + h * 0.28f, w * 0.52f, h * 0.56f, w * 0.05f);
                        RP(g, pen, x + w * 0.16f, y + h * 0.14f, w * 0.52f, h * 0.56f, w * 0.05f);
                        break;

                    case "sparkle":
                        g.DrawLine(pen, x + w * 0.50f, y + h * 0.14f, x + w * 0.50f, y + h * 0.54f);
                        g.DrawLine(pen, x + w * 0.30f, y + h * 0.34f, x + w * 0.70f, y + h * 0.34f);
                        g.DrawLine(pen, x + w * 0.24f, y + h * 0.72f, x + w * 0.76f, y + h * 0.72f);
                        break;

                    case "check":
                        g.DrawLine(pen, x + w * 0.18f, y + h * 0.52f, x + w * 0.42f, y + h * 0.76f);
                        g.DrawLine(pen, x + w * 0.42f, y + h * 0.76f, x + w * 0.84f, y + h * 0.24f);
                        break;

                    case "minimize":
                        g.DrawLine(pen, x + w * 0.24f, y + h * 0.58f, x + w * 0.76f, y + h * 0.58f);
                        break;

                    case "maximize":
                        g.DrawRectangle(pen, x + w * 0.26f, y + h * 0.26f, w * 0.48f, h * 0.48f);
                        break;

                    case "restorewin":
                        g.DrawRectangle(pen, x + w * 0.24f, y + h * 0.34f, w * 0.40f, h * 0.40f);
                        g.DrawLine(pen, x + w * 0.36f, y + h * 0.34f, x + w * 0.36f, y + h * 0.24f);
                        g.DrawLine(pen, x + w * 0.36f, y + h * 0.24f, x + w * 0.74f, y + h * 0.24f);
                        g.DrawLine(pen, x + w * 0.74f, y + h * 0.24f, x + w * 0.74f, y + h * 0.62f);
                        break;

                    case "close":
                        g.DrawLine(pen, x + w * 0.28f, y + h * 0.28f, x + w * 0.72f, y + h * 0.72f);
                        g.DrawLine(pen, x + w * 0.72f, y + h * 0.28f, x + w * 0.28f, y + h * 0.72f);
                        break;

                    case "dot":
                    default:
                        g.DrawEllipse(pen, x + w * 0.24f, y + h * 0.24f, w * 0.52f, h * 0.52f);
                        g.FillEllipse(solid, x + w * 0.44f, y + h * 0.44f, w * 0.12f, h * 0.12f);
                        break;
                }
            }

            g.SmoothingMode = oldSmoothing;
        }
    }
}
