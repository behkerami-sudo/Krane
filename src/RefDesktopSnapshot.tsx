import { useState, useEffect } from "react";
import {
  Bluetooth,
  Calculator,
  Cast,
  Clock,
  Folder,
  Globe,
  Home,
  LayoutGrid,
  MapPin,
  MicOff,
  Moon,
  Plane,
  Radio,
  RotateCw,
  Settings,
  Terminal,
  Video,
  VideoOff,
  Wifi,
  VolumeX,
  BatteryCharging,
  Flashlight,
  SlidersHorizontal,
  ArrowUp,
  ChevronUp,
  ChevronDown,
  CircleDot,
  QrCode,
  Ban,
  Share2,
  Droplet,
  Scan,
  ArrowDownCircle,
  Smartphone,
  Nfc,
  BellOff,
  Sparkles,
  Sun,
} from "lucide-react";

// Crisp 1:1 visual snapshot mirroring /krane-next/qml/widgets/* (9x6 grid + floating centered dock).
export function RefDesktopSnapshot() {
  const [sec, setSec] = useState(5);
  const [timerOn, setTimerOn] = useState(false);

  useEffect(() => {
    if (!timerOn) return;
    const id = window.setInterval(() => setSec((s) => s + 1), 1000);
    return () => window.clearInterval(id);
  }, [timerOn]);

  const fmtTimer = (s: number) => {
    const h = Math.floor(s / 3600);
    const m = Math.floor((s % 3600) / 60);
    const r = s % 60;
    return [h, m, r].map((v) => String(v).padStart(2, "0")).join(":");
  };

  const dotFont: React.CSSProperties = {
    fontFamily: "'Courier New', ui-monospace, monospace",
    letterSpacing: "0.08em",
    fontWeight: 700,
  };

  return (
    <div className="w-full rounded-xl bg-[#ECEEF2] p-3 sm:p-5 select-none text-[#151618]">
      {/* 9-column x 6-row responsive miniature canvas matching ConfigService::applyReferenceShowcaseLayout() */}
      <div className="grid grid-cols-3 sm:grid-cols-6 lg:grid-cols-9 gap-2 sm:gap-2.5">
        {/* ROW 1 */}
        {/* A1 Weather Hi/Lo Circle */}
        <div className="aspect-square rounded-full bg-white border border-[#E2E5EB] flex flex-col items-center justify-center gap-0.5">
          <div className="flex items-center gap-1 text-[13px] font-light">
            <ChevronUp className="w-3 h-3" /> 15°
          </div>
          <div className="flex items-center gap-1 text-[13px] font-light">
            <ChevronDown className="w-3 h-3" /> 7°
          </div>
        </div>

        {/* B1 Power + Cast + Data saver */}
        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center">
            <BatteryCharging className="w-3.5 h-3.5" />
          </div>
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center">
            <Cast className="w-3.5 h-3.5" />
          </div>
          <div className="col-span-2 rounded-full bg-white border border-[#E2E5EB] px-2 flex items-center gap-1.5 text-[9px] font-medium">
            <CircleDot className="w-3 h-3 shrink-0" /> Data saver
          </div>
        </div>

        {/* C1 Steps & Streak */}
        <div className="aspect-square rounded-2xl bg-white border border-[#E2E5EB] p-2 flex flex-col justify-between">
          <div>
            <div className="text-[7px] text-[#8D9098] tracking-wider font-semibold">TOTAL STEPS</div>
            <div className="text-[14px] leading-tight mt-0.5" style={dotFont}>5,543</div>
          </div>
          <div>
            <div className="text-[7px] text-[#8D9098] tracking-wider font-semibold">STREAK</div>
            <div className="text-[11px] leading-tight mt-0.5" style={dotFont}>3 DAYS</div>
          </div>
        </div>

        {/* D1 Screen Time Dots */}
        <div className="aspect-square rounded-2xl bg-[#1B1B1D] text-white p-2 flex flex-col justify-between">
          <div className="grid grid-cols-10 gap-[2px]">
            {Array.from({ length: 30 }).map((_, i) => (
              <span
                key={i}
                className={`w-[4px] h-[4px] rounded-full ${i % 10 < 7 ? "bg-white" : "bg-[#D71921]"}`}
              />
            ))}
          </div>
          <div>
            <div className="text-[16px] font-light leading-none">
              6<span className="text-[9px]">H</span> 20
            </div>
            <div className="text-[7px] text-[#7C8088] mt-1 tracking-wider">TOTAL TIME</div>
          </div>
        </div>

        {/* E1 Music Dot Card */}
        <div className="aspect-square rounded-2xl bg-[#1B1B1D] text-white p-2 flex flex-col justify-between">
          <div className="flex items-start justify-between">
            <div className="w-10 h-10 rounded-lg bg-[#3A3B40] flex items-center justify-center text-white font-bold text-sm">
              ♪
            </div>
            <span className="w-4 h-4 rounded-full bg-white text-[#1B1B1D] text-[8px] font-bold flex items-center justify-center">
              ≡
            </span>
          </div>
          <div>
            <div className="text-[7px] text-[#EAECEF] truncate">Jim Hall - Concierto</div>
            <div className="w-full h-[2px] bg-[#3B3D42] rounded mt-1">
              <div className="w-2/5 h-full bg-white rounded" />
            </div>
          </div>
        </div>

        {/* F1 Coordinates */}
        <div className="aspect-square rounded-full bg-white border border-[#E2E5EB] px-2 flex flex-col items-center justify-center gap-1 text-[6.5px] font-medium">
          <div>⊕ 51°30'49.2"N</div>
          <div>⊖ 0°05'30.4"W</div>
          <div>△ 108 ft</div>
        </div>

        {/* G1 Analog Clock Light */}
        <div className="aspect-square rounded-full bg-white border border-[#E2E5EB] relative flex items-center justify-center">
          <svg viewBox="0 0 100 100" className="w-full h-full">
            {Array.from({ length: 12 }).map((_, i) => {
              const a = (i / 12) * Math.PI * 2 - Math.PI / 2;
              return (
                <line
                  key={i}
                  x1={50 + Math.cos(a) * 39}
                  y1={50 + Math.sin(a) * 39}
                  x2={50 + Math.cos(a) * 45}
                  y2={50 + Math.sin(a) * 45}
                  stroke="#151618"
                  strokeWidth="2.4"
                  strokeLinecap="round"
                />
              );
            })}
            <line x1="50" y1="50" x2="36" y2="41" stroke="#151618" strokeWidth="3.6" strokeLinecap="round" />
            <line x1="50" y1="50" x2="66" y2="33" stroke="#151618" strokeWidth="2.6" strokeLinecap="round" />
            <line x1="50" y1="56" x2="66" y2="24" stroke="#D71921" strokeWidth="1.6" strokeLinecap="round" />
            <circle cx="60" cy="34" r="3.4" fill="#D71921" />
          </svg>
        </div>

        {/* H1 Over Limit Red */}
        <div className="aspect-square rounded-2xl bg-[#D71921] text-white p-2 flex flex-col justify-between">
          <div>
            <div className="text-[12px] font-medium">30m</div>
            <div className="text-[7px] text-[#FFD4D6] tracking-wider">OVER LIMIT</div>
          </div>
          <div className="text-[11px]" style={dotFont}>16H 32M</div>
        </div>

        {/* I1 Pair New Device */}
        <div className="aspect-square rounded-2xl bg-[#1B1B1D] text-[#DCDFE6] p-2 flex flex-col items-center justify-center text-center text-[9px] leading-tight" style={dotFont}>
          <div>PAIR</div>
          <div>NEW DEVICE</div>
        </div>

        {/* ROW 2 */}
        {/* A2 QR + DND + Torch */}
        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="rounded-xl bg-[#1B1B1D] text-white flex items-center justify-center">
            <QrCode className="w-3.5 h-3.5" />
          </div>
          <div className="rounded-full bg-[#D71921] text-white flex flex-col items-center justify-center text-[5.5px]">
            <Ban className="w-3 h-3" /> DND
          </div>
          <div className="col-span-2 rounded-full bg-white border border-[#E2E5EB] px-2 flex items-center gap-1.5 text-[9px]">
            <Flashlight className="w-3 h-3" /> Torch
          </div>
        </div>

        {/* B2 App Limit */}
        <div className="aspect-square rounded-2xl bg-[#1B1B1D] text-white p-2 flex flex-col justify-between">
          <ArrowUp className="w-5 h-5 text-[#D71921]" />
          <div>
            <div className="text-[15px] font-light leading-none">
              40 <span className="text-[8px]">MIN</span>
            </div>
            <div className="text-[7px] text-[#7E828B] mt-1">OVER LIMIT</div>
          </div>
        </div>

        {/* C2 Media Privacy Cluster */}
        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center">
            <Cast className="w-3 h-3" />
          </div>
          <div className="rounded-xl bg-[#1B1B1D] text-white flex items-center justify-center">
            <Terminal className="w-3 h-3" />
          </div>
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center">
            <Droplet className="w-3 h-3" />
          </div>
          <div className="rounded-xl bg-[#D71921] text-white flex items-center justify-center">
            <VideoOff className="w-3 h-3" />
          </div>
        </div>

        {/* D2+E2 Weekly Screen Time Wide */}
        <div className="col-span-2 rounded-2xl bg-white border border-[#E2E5EB] p-2.5 flex flex-col justify-between">
          <div className="flex items-end justify-around h-12">
            {[
              { l: 0.9, o: true },
              { l: 0.88, o: true },
              { l: 0.5, o: false },
              { l: 0.45, o: false },
              { l: 0.7, o: true },
              { l: 0.58, o: true },
              { l: 0.92, o: true },
            ].map((b, i) => (
              <div key={i} className="flex items-end h-full">
                <div className="flex gap-[2px]" style={{ marginBottom: `${Math.round(b.l * 34)}px` }}>
                  {[0, 1, 2].map((d) => (
                    <span
                      key={d}
                      className={`w-[4px] h-[4px] rounded-full ${b.o ? "bg-[#D71921]" : "bg-[#151618]"}`}
                    />
                  ))}
                </div>
              </div>
            ))}
          </div>
          <div className="flex justify-around text-[6px] text-[#8D9098] font-medium">
            {["SUN 9H26", "MON 9H14", "TUE 5H35", "WED 5H16", "THU 8H11", "FRI 6H34", "SAT 9H34"].map((d) => (
              <span key={d}>{d.split(" ")[0]}</span>
            ))}
          </div>
        </div>

        {/* F2 Photo Frame 1 */}
        <div className="aspect-square rounded-2xl bg-white border border-[#E2E5EB] p-1.5">
          <div className="w-full h-full rounded-xl bg-gradient-to-br from-[#E4E6EB] via-[#9EA4B0] to-[#3A3234]" />
        </div>

        {/* G2 Auto Rotate Circle */}
        <div className="aspect-square rounded-full bg-[#1B1B1D] text-white flex flex-col items-center justify-center gap-1 text-[8px]">
          <RotateCw className="w-4 h-4" />
          Auto Rotate
        </div>

        {/* H2 Capture Cluster */}
        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center">
            <Scan className="w-3 h-3" />
          </div>
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center">
            <ArrowDownCircle className="w-3 h-3" />
          </div>
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center">
            <Video className="w-3 h-3" />
          </div>
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center">
            <MicOff className="w-3 h-3" />
          </div>
        </div>

        {/* I2 Photo Frame 2 */}
        <div className="aspect-square rounded-2xl bg-white border border-[#E2E5EB] p-1.5">
          <div className="w-full h-full rounded-xl bg-gradient-to-b from-[#D9E1E8] via-[#8E9EA9] to-[#1E2228]" />
        </div>

        {/* ROW 3 */}
        {/* A3 Extra Dim + Nearby Share */}
        <div className="aspect-square flex flex-col gap-1.5">
          <div className="flex-1 rounded-full bg-white border border-[#E2E5EB] px-2 flex items-center gap-1.5 text-[8.5px]">
            <ArrowDownCircle className="w-3 h-3" /> Extra Dim
          </div>
          <div className="flex-1 rounded-full bg-[#1B1B1D] text-white px-2 flex items-center gap-1.5 text-[8.5px]">
            <Share2 className="w-3 h-3" /> Nearby Share
          </div>
        </div>

        {/* B3 REC Red */}
        <div className="aspect-square rounded-full bg-[#D71921] text-white flex items-center justify-center text-[11px] font-medium tracking-wider">
          REC
        </div>

        {/* C3 Analog Dark */}
        <div className="aspect-square rounded-full bg-[#1B1B1D] relative flex items-center justify-center">
          <svg viewBox="0 0 100 100" className="w-full h-full">
            <line x1="50" y1="50" x2="31" y2="39" stroke="#FFFFFF" strokeWidth="7" strokeLinecap="round" />
            <line x1="50" y1="50" x2="77" y2="36" stroke="#9C9EA5" strokeWidth="5.5" strokeLinecap="round" />
            <circle cx="38" cy="84" r="3.8" fill="#D71921" />
          </svg>
        </div>

        {/* D3 Weather Mini Cluster */}
        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center">
            <Sun className="w-3 h-3" />
          </div>
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center">
            <Home className="w-3 h-3" />
          </div>
          <div className="rounded-full bg-[#D71921] text-white flex items-center justify-center text-[10px] font-light">
            34°
          </div>
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center text-[10px] font-medium">
            °C
          </div>
        </div>

        {/* E3 Dot Burst */}
        <div className="aspect-square rounded-2xl bg-[#1B1B1D] flex items-center justify-center text-white text-xl">
          ✦
        </div>

        {/* F3 Timer Circle (interactive!) */}
        <button
          type="button"
          onClick={() => setTimerOn((v) => !v)}
          className="aspect-square rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center gap-1.5 text-[10px] font-medium cursor-pointer"
          title="Click to start/pause stopwatch preview"
        >
          <span className={`w-2 h-2 rounded-full bg-[#D71921] ${timerOn ? "animate-pulse" : ""}`} />
          {fmtTimer(sec)}
        </button>

        {/* G3 Bluetooth + Mobile Data */}
        <div className="aspect-square flex flex-col gap-1.5">
          <div className="flex-1 rounded-full bg-[#1B1B1D] text-white px-2 flex items-center gap-1.5 text-[8.5px]">
            <Bluetooth className="w-3 h-3" /> Bluetooth
          </div>
          <div className="flex-1 rounded-full bg-white border border-[#E2E5EB] px-2 flex items-center gap-1.5 text-[8.5px]">
            <Radio className="w-3 h-3" /> Mobile Data
          </div>
        </div>

        {/* H3 Aeroplane Mode */}
        <div className="aspect-square rounded-full bg-white border border-[#E2E5EB] flex flex-col items-center justify-center gap-1 text-[8px] text-center leading-tight">
          <Plane className="w-4 h-4" />
          Aeroplane<br />mode
        </div>

        {/* I3 Conn Mini */}
        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="rounded-xl bg-white border border-[#E2E5EB] flex items-center justify-center">
            <VolumeX className="w-3 h-3" />
          </div>
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center">
            <Clock className="w-3 h-3" />
          </div>
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center">
            <Wifi className="w-3 h-3" />
          </div>
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center">
            <CircleDot className="w-3 h-3" />
          </div>
        </div>

        {/* ROW 4 */}
        {/* A4 Hotspot + WiFi + Terminal */}
        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="col-span-2 rounded-full bg-[#1B1B1D] text-white px-2 flex items-center gap-1.5 text-[8.5px]">
            <Radio className="w-3 h-3" /> Hotspot
          </div>
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center">
            <Wifi className="w-3 h-3" />
          </div>
          <div className="rounded-xl bg-white border border-[#E2E5EB] flex items-center justify-center">
            <Terminal className="w-3 h-3" />
          </div>
        </div>

        {/* B4 Earbuds Connect */}
        <div className="aspect-square rounded-2xl bg-white border border-[#E2E5EB] flex flex-col items-center justify-center gap-1">
          <div className="flex gap-2">
            <div className="w-2.5 h-6 rounded-full bg-[#1B1B1D]" />
            <div className="w-2.5 h-6 rounded-full bg-[#1B1B1D]" />
          </div>
          <div className="text-[7px]" style={dotFont}>CONNECT</div>
        </div>

        {/* C4 Photo Frame 3 */}
        <div className="aspect-square rounded-2xl bg-white border border-[#E2E5EB] p-1.5">
          <div className="w-full h-full rounded-xl bg-gradient-to-br from-[#F6F7F9] via-[#DDE1E7] to-[#BFC6D0]" />
        </div>

        {/* D4 L/H + Airplane + Dark Mode */}
        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="rounded-full bg-white border border-[#E2E5EB] flex flex-col items-center justify-center text-[6px] leading-tight">
            <span>L 16°</span><span>H 35°</span>
          </div>
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center">
            <Plane className="w-3 h-3" />
          </div>
          <div className="col-span-2 rounded-full bg-[#1B1B1D] text-white px-2 flex items-center gap-1.5 text-[8.5px]">
            <Moon className="w-3 h-3" /> Dark mode
          </div>
        </div>

        {/* E4 Vertical Dot Clock + Rotate + DND */}
        <div className="aspect-square grid grid-cols-2 gap-1.5">
          <div className="rounded-full bg-[#1B1B1D] text-white flex flex-col items-center justify-center text-[11px] leading-tight" style={dotFont}>
            <span>22</span>
            <span>10</span>
          </div>
          <div className="flex flex-col gap-1.5">
            <div className="flex-1 rounded-xl bg-white border border-[#E2E5EB] flex items-center justify-center">
              <RotateCw className="w-3 h-3" />
            </div>
            <div className="flex-1 rounded-full bg-[#D71921] text-white flex items-center justify-center">
              <BellOff className="w-3 h-3" />
            </div>
          </div>
        </div>

        {/* F4+G4 Wide 6-Day Weather Forecast */}
        <div className="col-span-2 rounded-2xl bg-[#1B1B1D] text-white p-2.5 flex flex-col justify-between">
          <div className="flex items-center justify-between">
            <div className="flex items-baseline gap-1.5">
              <span className="text-lg font-light">30°</span>
              <span className="text-[7px] text-[#A3A7B0]">H 35° / L 16°</span>
            </div>
            <div className="text-right leading-tight">
              <div className="text-[8px] font-medium">Toronto</div>
              <div className="text-[7px] text-[#9397A0]">Partly Cloudy</div>
            </div>
          </div>
          <div className="flex justify-between text-[6px] text-[#9CA0A9] pt-1">
            {["WED", "THU", "FRI", "SAT", "SUN", "MON"].map((d) => (
              <div key={d} className="text-center">
                <div>{d}</div>
                <div className="text-white text-[7px] mt-0.5">-3°</div>
              </div>
            ))}
          </div>
        </div>

        {/* H4 Date Serif 29 */}
        <div className="aspect-square rounded-2xl bg-white border border-[#E2E5EB] flex items-center justify-center text-4xl font-serif">
          29
        </div>

        {/* I4 Location Access Red */}
        <div className="aspect-square rounded-full bg-[#D71921] text-white flex flex-col items-center justify-center gap-1 text-[8px] text-center leading-tight">
          <MapPin className="w-4 h-4" />
          Location<br />access
        </div>

        {/* ROW 5 */}
        <div className="aspect-square rounded-full bg-white border border-[#E2E5EB] flex flex-col items-center justify-center gap-1 text-[8px] text-center leading-tight">
          <MapPin className="w-4 h-4" />
          Location<br />access
        </div>

        <div className="aspect-square rounded-2xl bg-[#1B1B1D] text-white p-2 flex flex-col justify-between">
          <div className="text-[9px]" style={dotFont}>43,465</div>
          <div className="grid grid-cols-6 gap-1">
            {Array.from({ length: 18 }).map((_, i) => (
              <span
                key={i}
                className={`rounded-full ${i === 5 ? "w-2 h-2 bg-white" : i < 12 ? "w-1.5 h-1.5 bg-[#6E7077]" : "w-1 h-1 bg-[#3E4046]"}`}
              />
            ))}
          </div>
        </div>

        <div className="aspect-square rounded-full bg-[#1B1B1D] text-white flex items-center justify-center text-lg">
          ◈
        </div>

        <div className="aspect-square rounded-2xl bg-white border border-[#E2E5EB] p-2 flex flex-col justify-between">
          <div className="text-[8px] text-[#3D4047]" style={dotFont}>TUESDAY</div>
          <div className="text-[12px]" style={dotFont}>GMT+1</div>
        </div>

        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center"><Moon className="w-3 h-3" /></div>
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center"><SlidersHorizontal className="w-3 h-3" /></div>
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center"><MapPin className="w-3 h-3" /></div>
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center"><Smartphone className="w-3 h-3" /></div>
        </div>

        <div className="aspect-square rounded-full bg-[#1B1B1D] text-white relative flex items-center justify-center text-[7px] font-semibold">
          <span className="absolute top-1.5 text-[#D71921]">N</span>
          <span className="absolute bottom-1.5 text-[#8E929B]">S</span>
          <span className="absolute left-1.5 text-[#8E929B]">W</span>
          <span className="absolute right-1.5 text-[#8E929B]">E</span>
          <ArrowUp className="w-4 h-4" />
        </div>

        <div className="aspect-square rounded-full bg-[#1B1B1D] text-white flex flex-col items-center justify-center gap-1 text-[8px] text-center leading-tight">
          <CircleDot className="w-4 h-4" />
          Screen<br />recorder
        </div>

        <div className="aspect-square flex flex-col gap-1.5">
          <div className="flex-1 rounded-full bg-white border border-[#E2E5EB] px-2 flex items-center gap-1.5 text-[8px]">
            <Calculator className="w-3 h-3" /> Calculator
          </div>
          <div className="flex-1 rounded-full bg-white border border-[#E2E5EB] px-2 flex items-center gap-1.5 text-[7.5px]">
            <BatteryCharging className="w-3 h-3" /> Battery Saver
          </div>
        </div>

        <div className="aspect-square flex flex-col gap-1.5">
          <div className="flex-1 rounded-full bg-white border border-[#E2E5EB] px-2 flex items-center gap-1.5 text-[7.5px]">
            <Home className="w-3 h-3" /> Home Controls
          </div>
          <div className="flex-1 rounded-full bg-[#1B1B1D] text-white px-2 flex items-center gap-1.5 text-[8.5px]">
            <Nfc className="w-3 h-3" /> NFC
          </div>
        </div>

        {/* ROW 6 */}
        <div className="col-span-2 rounded-2xl bg-[#1B1B1D] text-[#DCDFE6] p-2.5 flex flex-col justify-between">
          <div className="text-[7px] leading-[1.35]" style={dotFont}>
            <div>STANSTED AIRPORT</div>
            <div>RYANAIR FLIGHT</div>
            <div>LDN TO BER</div>
            <div>IN 19 MIN</div>
          </div>
          <div className="text-[6.5px] text-[#9C9FA8] pt-1">Stansted Airport · 16:45 - 20:15</div>
        </div>

        <div className="aspect-square rounded-full bg-[#D71921] text-white flex flex-col items-center justify-center gap-1 text-[8px] text-center leading-tight">
          <MicOff className="w-4 h-4" />
          Mic<br />access
        </div>

        <div className="aspect-square grid grid-cols-2 grid-rows-2 gap-1.5">
          <div className="rounded-full bg-[#1B1B1D] text-white flex items-center justify-center"><Share2 className="w-3 h-3" /></div>
          <div className="rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center"><CircleDot className="w-3 h-3" /></div>
          <div className="col-span-2 rounded-full bg-white border border-[#E2E5EB] px-2 flex items-center gap-1.5 text-[7.5px]">
            <Moon className="w-3 h-3" /> Bedtime mode
          </div>
        </div>

        <div className="aspect-square rounded-2xl bg-[#1B1B1D] text-white flex flex-col items-center justify-center gap-2">
          <span className="text-[8px] tracking-widest text-[#D7DAE2]">BALANCED</span>
          <div className="w-8 h-4 border-t-[3px] border-l-[3px] border-r-[3px] border-white rounded-t-full relative">
            <span className="absolute bottom-0 left-1/2 -translate-x-1/2 w-1.5 h-1.5 rounded-full bg-[#D71921]" />
          </div>
        </div>

        <div className="aspect-square rounded-2xl bg-white border border-[#E2E5EB] flex items-center justify-center">
          <div className="w-7 h-10 rounded-md border-2 border-dotted border-[#151618] flex flex-col items-center justify-center text-[8px]" style={dotFont}>
            <div>• •</div>
            <div>‿</div>
          </div>
        </div>

        <div className="aspect-square flex flex-col gap-1.5">
          <div className="flex-1 rounded-full bg-[#1B1B1D] text-white px-2 flex items-center gap-1.5 text-[8.5px]">
            <Sparkles className="w-3 h-3" /> Sunny
          </div>
          <div className="flex-1 rounded-full bg-[#1B1B1D] text-white px-2 flex items-center gap-1.5 text-[8.5px]">
            <Smartphone className="w-3 h-3" /> TV remote
          </div>
        </div>

        <div className="aspect-square rounded-2xl bg-[#1B1B1D] p-2 relative overflow-hidden flex items-center justify-center">
          <div className="absolute inset-0 bg-[repeating-linear-gradient(90deg,#18191C_0px,#18191C_3px,#6B6F78_3px,#6B6F78_5px)] opacity-70" />
          <span className="absolute top-1.5 right-1.5 w-3.5 h-3.5 rounded-full bg-white text-[#1B1B1D] text-[7px] font-bold flex items-center justify-center">
            ≡
          </span>
        </div>

        <div className="aspect-square rounded-full bg-white border border-[#E2E5EB] flex items-center justify-center">
          <div className="grid grid-cols-5 gap-[2px]">
            {[0,1,1,1,0, 1,1,1,1,1, 1,1,1,1,1, 0,0,0,0,0, 0,1,0,1,0].map((v, i) => (
              <span key={i} className={`w-[5px] h-[5px] rounded-full ${v ? "bg-[#151618]" : "bg-transparent"}`} />
            ))}
          </div>
        </div>
      </div>

      {/* Floating Centered Rounded Bottom Dock (panelFloating: true, panelWidthPercent: 94, radius: 22px) */}
      <div className="mt-4 mx-auto w-[94%] h-11 rounded-[18px] bg-white/95 border border-[#CFD4DF] px-4 flex items-center justify-between">
        <div className="w-16 hidden sm:block" />
        <div className="flex items-center gap-4 text-[#151618]">
          <LayoutGrid className="w-4 h-4 text-[#D71921]" />
          <Folder className="w-4 h-4" />
          <Terminal className="w-4 h-4" />
          <Globe className="w-4 h-4" />
          <Settings className="w-4 h-4" />
        </div>
        <div className="flex items-center gap-2 text-[10px] font-medium text-[#525663]">
          <Wifi className="w-3 h-3" />
          <span>19:42</span>
        </div>
      </div>
    </div>
  );
}
