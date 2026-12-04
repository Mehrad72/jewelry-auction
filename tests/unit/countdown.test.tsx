import { act, render, screen } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

const refresh = vi.fn();
vi.mock("next/navigation", () => ({ useRouter: () => ({ refresh }) }));

import { Countdown } from "@/components/countdown";

const SERVER_NOW = "2026-12-04T12:00:00.000Z";
const inSeconds = (s: number) => new Date(Date.parse(SERVER_NOW) + s * 1000).toISOString();

describe("Countdown", () => {
  beforeEach(() => {
    vi.useFakeTimers();
    refresh.mockClear();
  });
  afterEach(() => {
    vi.useRealTimers();
  });

  it("shows the time left on the server clock", () => {
    render(<Countdown endsAt={inSeconds(3)} serverNow={SERVER_NOW} />);
    expect(screen.getByTestId("countdown")).toHaveTextContent("00:03");
  });

  it("ignores a wrong device clock", () => {
    vi.setSystemTime(Date.parse(SERVER_NOW) + 600_000); // device 10 min fast
    render(<Countdown endsAt={inSeconds(120)} serverNow={SERVER_NOW} />);
    expect(screen.getByTestId("countdown")).toHaveTextContent("02:00");
  });

  it("shows Ended at zero and refreshes the page once", () => {
    render(<Countdown endsAt={inSeconds(3)} serverNow={SERVER_NOW} />);
    act(() => {
      vi.advanceTimersByTime(3_000);
    });
    expect(screen.getByTestId("countdown")).toHaveTextContent("Ended");
    expect(refresh).toHaveBeenCalledTimes(1);

    act(() => {
      vi.advanceTimersByTime(5_000);
    });
    expect(refresh).toHaveBeenCalledTimes(1);
  });

  it("prefixes the label", () => {
    render(<Countdown endsAt={inSeconds(60)} serverNow={SERVER_NOW} label="Ends in" />);
    expect(screen.getByTestId("countdown").textContent).toMatch(/^Ends in 01:00$/);
  });
});
