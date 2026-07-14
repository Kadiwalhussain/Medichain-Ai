"use client";

import {
  Area,
  AreaChart,
  CartesianGrid,
  Legend,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts";

import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { mockHealthTrends } from "@/lib/mock/patient-data";

const chartData = mockHealthTrends.map((r) => ({
  ...r,
  label: new Date(r.date + "T12:00:00").toLocaleDateString("en-US", {
    month: "short",
    day: "numeric",
  }),
}));

export function HealthChart() {
  return (
    <Card className="border-border/50 bg-card/60 shadow-soft backdrop-blur-xl">
      <CardHeader className="pb-2">
        <CardTitle className="text-base sm:text-lg">
          Health trends
        </CardTitle>
        <p className="text-sm text-muted-foreground">
          Mock home readings — blood pressure & fasting glucose (last 12 weeks)
        </p>
      </CardHeader>
      <CardContent className="pt-2">
        <div className="h-[280px] w-full min-w-0 sm:h-[300px]">
          <ResponsiveContainer width="100%" height="100%">
            <AreaChart
              data={chartData}
              margin={{ top: 8, right: 8, left: 0, bottom: 0 }}
            >
              <defs>
                <linearGradient id="sysFill" x1="0" y1="0" x2="0" y2="1">
                  <stop
                    offset="0%"
                    stopColor="hsl(217 100% 52%)"
                    stopOpacity={0.35}
                  />
                  <stop
                    offset="100%"
                    stopColor="hsl(217 100% 52%)"
                    stopOpacity={0}
                  />
                </linearGradient>
                <linearGradient id="gluFill" x1="0" y1="0" x2="0" y2="1">
                  <stop
                    offset="0%"
                    stopColor="hsl(172 100% 38%)"
                    stopOpacity={0.3}
                  />
                  <stop
                    offset="100%"
                    stopColor="hsl(172 100% 38%)"
                    stopOpacity={0}
                  />
                </linearGradient>
              </defs>
              <CartesianGrid
                strokeDasharray="3 3"
                className="stroke-border/60"
                vertical={false}
              />
              <XAxis
                dataKey="label"
                tickLine={false}
                axisLine={false}
                tick={{ fontSize: 11 }}
                className="fill-muted-foreground"
                interval="preserveStartEnd"
              />
              <YAxis
                tickLine={false}
                axisLine={false}
                tick={{ fontSize: 11 }}
                width={36}
                className="fill-muted-foreground"
              />
              <Tooltip
                contentStyle={{
                  borderRadius: 12,
                  border: "1px solid hsl(var(--border))",
                  background: "hsl(var(--card))",
                  boxShadow: "0 8px 24px rgba(0,0,0,0.08)",
                  fontSize: 12,
                }}
              />
              <Legend
                wrapperStyle={{ fontSize: 12, paddingTop: 8 }}
                iconType="circle"
              />
              <Area
                type="monotone"
                dataKey="systolic"
                name="Systolic (mmHg)"
                stroke="hsl(217 100% 52%)"
                fill="url(#sysFill)"
                strokeWidth={2}
                dot={false}
                activeDot={{ r: 4 }}
              />
              <Area
                type="monotone"
                dataKey="diastolic"
                name="Diastolic (mmHg)"
                stroke="hsl(217 80% 65%)"
                fill="transparent"
                strokeWidth={1.5}
                strokeDasharray="4 4"
                dot={false}
              />
              <Area
                type="monotone"
                dataKey="glucose"
                name="Glucose (mg/dL)"
                stroke="hsl(172 100% 38%)"
                fill="url(#gluFill)"
                strokeWidth={2}
                dot={false}
                activeDot={{ r: 4 }}
              />
            </AreaChart>
          </ResponsiveContainer>
        </div>
      </CardContent>
    </Card>
  );
}
