import { useEffect, useState } from 'react';
import { supabase, Booking, Schedule, Ship as Vessel } from '../lib/supabase';
import { Ticket, Clock, Ship, DollarSign, TrendingUp, RefreshCw, ArrowRight, Activity, Map } from 'lucide-react';
import { Link } from 'react-router-dom';

interface Stats {
  totalBookings: number;
  totalRevenue: number;
  activeSchedules: number;
  totalShips: number;
}

interface RecentBooking extends Booking {
  user?: { name: string; email: string };
  trip_schedules: Schedule & {
    origin_port: { city: string; code: string };
    destination_port: { city: string; code: string };
    ships: { name: string };
  };
}

interface VesselStatus {
  name: string;
  status: 'On Route' | 'Docked' | 'Maintenance';
  location: string;
}

export default function Dashboard() {
  const [stats, setStats] = useState<Stats>({
    totalBookings: 0,
    totalRevenue: 0,
    activeSchedules: 0,
    totalShips: 0,
  });
  const [recentBookings, setRecentBookings] = useState<RecentBooking[]>([]);
  const [vesselStatuses, setVesselStatuses] = useState<VesselStatus[]>([]);
  const [loading, setLoading] = useState(true);

  const fetchData = async () => {
    setLoading(true);
    try {
      const now = new Date().toISOString();

      const [bookingsRes, schedulesRes, shipsRes] = await Promise.all([
        supabase.from('bookings').select('total_price'),
        supabase.from('trip_schedules').select('id').gte('departure_time', now),
        supabase.from('vessels').select('id, name'),
      ]);

      const bookings = (bookingsRes.data || []);
      const totalRevenue = bookings.reduce((sum, b) => sum + (b.total_price || 0), 0);

      setStats({
        totalBookings: bookings.length,
        totalRevenue,
        activeSchedules: (schedulesRes.data || []).length,
        totalShips: (shipsRes.data || []).length,
      });

        // Robustly fetch recent bookings without relying on PostgREST relationship cache
        const { data: baseRecent, error: baseRecentErr } = await supabase
          .from('bookings')
          .select('*')
          .order('created_at', { ascending: false })
          .limit(5);

        if (baseRecentErr) {
          console.error('Error fetching recent bookings:', baseRecentErr);
          setRecentBookings([]);
        } else {
          const recentList = baseRecent || [];
          const scheduleIds = Array.from(new Set(recentList.map((b: any) => b.schedule_id).filter(Boolean)));
          const userIds = Array.from(new Set(recentList.map((b: any) => b.user_id).filter(Boolean)));

          // Fetch related data in best-effort manner
          let schedules: any[] = [];
          try {
            if (scheduleIds.length > 0) {
              const { data: sData, error: sErr } = await supabase.from('trip_schedules').select('*').in('id', scheduleIds);
              if (sErr) throw sErr;
              schedules = sData || [];
            }
          } catch (e) {
            console.warn('Could not fetch trip_schedules for dashboard.', e);
          }

          const vesselIds = Array.from(new Set(schedules.map((s: any) => s.vessel_id).filter(Boolean)));
          const portIds = Array.from(new Set(schedules.flatMap((s: any) => [s.origin_port_id, s.destination_port_id]).filter(Boolean)));

          let vessels: any[] = [];
          if (vesselIds.length > 0) {
            try {
              const { data: vData, error: vErr } = await supabase.from('vessels').select('id,name').in('id', vesselIds);
              if (vErr) throw vErr;
              vessels = vData || [];
            } catch (e) {
              console.warn('Could not fetch vessels for dashboard.', e);
            }
          }

          let ports: any[] = [];
          if (portIds.length > 0) {
            try {
              const { data: pData, error: pErr } = await supabase.from('ports').select('id,city,code').in('id', portIds);
              if (pErr) throw pErr;
              ports = pData || [];
            } catch (e) {
              console.warn('Could not fetch ports for dashboard.', e);
            }
          }

          // Users
          const usersMap: Record<string, any> = {};
          if (userIds.length > 0) {
            try {
              const { data: uData, error: uErr } = await supabase.from('users').select('id,name,email').in('id', userIds);
              if (uErr) throw uErr;
              (uData || []).forEach((u: any) => { usersMap[u.id] = u; });
            } catch (e) {
              console.warn('Could not fetch users for dashboard.', e);
            }
          }

          const scheduleMap: Record<string, any> = {};
          schedules.forEach((s: any) => {
            scheduleMap[s.id] = {
              ...s,
              origin_port: ports.find((p: any) => p.id === s.origin_port_id) || { city: 'Unknown', code: 'UNK' },
              destination_port: ports.find((p: any) => p.id === s.destination_port_id) || { city: 'Unknown', code: 'UNK' },
              ships: vessels.find((v: any) => v.id === s.vessel_id) || { name: 'Unknown' }
            };
          });

          const enriched = (recentList || []).map((b: any) => ({
            ...b,
            user: usersMap[b.user_id] || { name: 'Guest Passenger', email: 'N/A' },
            trip_schedules: scheduleMap[b.schedule_id] || ({ id: b.schedule_id, origin_port: { city: 'Unknown', code: 'UNK' }, destination_port: { city: 'Unknown', code: 'UNK' }, ships: { name: 'Unknown' } } as any)
          }));

          setRecentBookings(enriched as RecentBooking[]);
        }

      // Determine Vessel Statuses based on active schedules
      const { data: activeTrips } = await supabase
        .from('trip_schedules')
        .select('*,ships:vessels!vessel_id(name),origin_port:ports!origin_port_id(city)')
        .lte('departure_time', now)
        .gte('arrival_time', now);

      const allVessels = (shipsRes.data || []) as Vessel[];
      const statuses: VesselStatus[] = allVessels.map(v => {
        const activeTrip = activeTrips?.find(t => t.vessel_id === v.id);
        return {
          name: v.name,
          status: activeTrip ? 'On Route' : 'Docked',
          location: activeTrip ? `En route from ${activeTrip.origin_port?.city}` : 'At Terminal',
        };
      });

      setVesselStatuses(statuses);

    } catch (error) {
      console.error('Error fetching dashboard data:', error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchData();

    // Real-time subscription for Vessel Monitor
    const subscription = supabase
      .channel('vessel-updates')
      .on('postgres_changes', { event: '*', schema: 'public', table: 'trip_schedules' }, () => {
        fetchData();
      })
      .subscribe();

    return () => {
      supabase.removeChannel(subscription);
    };
  }, []);

  const statCards = [
    { label: 'Total Revenue', value: `₱${stats.totalRevenue.toLocaleString()}`, icon: DollarSign, color: 'bg-gradient-to-br from-emerald-400 to-teal-600', trend: '+14.2%' },
    { label: 'Total Bookings', value: stats.totalBookings.toLocaleString(), icon: Ticket, color: 'bg-gradient-to-br from-blue-500 to-indigo-600', trend: '+8.1%' },
    { label: 'Active Trips', value: stats.activeSchedules.toLocaleString(), icon: Clock, color: 'bg-gradient-to-br from-violet-500 to-purple-600', trend: 'Live' },
    { label: 'Fleet Size', value: stats.totalShips.toLocaleString(), icon: Ship, color: 'bg-gradient-to-br from-orange-400 to-red-500', trend: 'Active' },
  ];

  if (loading && stats.totalBookings === 0) {
    return (
      <div className="flex items-center justify-center h-screen bg-gray-50">
        <div className="flex flex-col items-center gap-4">
          <div className="relative">
            <div className="w-16 h-16 border-4 border-blue-100 border-t-blue-600 rounded-full animate-spin"></div>
            <Ship className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-6 h-6 text-blue-600" />
          </div>
          <span className="text-gray-500 font-bold tracking-widest uppercase text-xs">Syncing Fleet Data...</span>
        </div>
      </div>
    );
  }

  return (
    <div className="p-4 sm:p-8 space-y-10 bg-gray-50 min-h-screen">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-6">
        <div>
          <h2 className="text-4xl font-black text-gray-900 tracking-tight">Fleet Intelligence</h2>
          <p className="text-gray-500 mt-1 font-medium flex items-center gap-2">
            <Activity className="w-4 h-4 text-green-500" />
            Real-time monitoring of ST Booking operations
          </p>
        </div>
        <button
          onClick={fetchData}
          disabled={loading}
          className="group p-4 bg-white border-2 border-gray-100 rounded-3xl hover:border-blue-500 hover:shadow-xl hover:shadow-blue-100 transition-all active:scale-95 disabled:opacity-50"
        >
           <RefreshCw className={`w-6 h-6 text-gray-600 group-hover:text-blue-600 ${loading ? 'animate-spin' : ''}`} />
        </button>
      </div>

      {/* Stats Grid */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-8">
        {statCards.map((stat) => {
          const Icon = stat.icon;
          return (
            <div key={stat.label} className="bg-white rounded-[40px] p-8 shadow-2xl shadow-gray-200/40 border border-gray-50 hover:scale-[1.02] transition-all group relative overflow-hidden">
              <div className="flex items-start justify-between relative z-10">
                <div className={`${stat.color} p-4 rounded-2xl shadow-lg shadow-gray-200 group-hover:rotate-6 transition-transform`}>
                  <Icon className="w-6 h-6 text-white" />
                </div>
                <span className={`text-[10px] font-black px-3 py-1.5 rounded-xl uppercase tracking-wider ${
                  stat.trend.includes('+') ? 'bg-green-100 text-green-700' : 'bg-blue-50 text-blue-600'
                }`}>
                  {stat.trend}
                </span>
              </div>
              <div className="mt-8 relative z-10">
                <p className="text-xs font-black text-gray-400 uppercase tracking-[0.2em]">{stat.label}</p>
                <p className="text-4xl font-black text-gray-900 mt-2">{stat.value}</p>
              </div>
              <div className="absolute -right-4 -bottom-4 opacity-[0.03] group-hover:opacity-[0.08] transition-opacity">
                <Icon size={120} />
              </div>
            </div>
          );
        })}
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-10">
        {/* Recent Bookings Table */}
        <div className="lg:col-span-2 bg-white rounded-[48px] shadow-2xl shadow-gray-200/50 border border-gray-50 overflow-hidden">
          <div className="p-10 border-b border-gray-50 flex items-center justify-between">
            <div className="flex items-center gap-4">
              <div className="w-12 h-12 rounded-2xl bg-blue-600 flex items-center justify-center shadow-lg shadow-blue-200">
                <TrendingUp className="w-6 h-6 text-white" />
              </div>
              <div>
                <h3 className="text-2xl font-black text-gray-900 tracking-tight">Live Reservations</h3>
                <p className="text-sm text-gray-400 font-medium">Latest passenger activity</p>
              </div>
            </div>
            <Link to="/bookings" className="px-6 py-3 bg-gray-50 text-gray-900 text-xs font-black rounded-2xl hover:bg-gray-900 hover:text-white transition-all flex items-center gap-2 group">
              VIEW LEDGER <ArrowRight className="w-4 h-4 group-hover:translate-x-1 transition-transform" />
            </Link>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="bg-gray-50/50">
                  <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Passenger</th>
                  <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Voyage Route</th>
                  <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Revenue</th>
                  <th className="px-10 py-6 text-center text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-50">
                {recentBookings.length === 0 ? (
                  <tr>
                    <td colSpan={4} className="px-10 py-24 text-center">
                      <div className="flex flex-col items-center gap-3 opacity-20">
                         <Ticket size={48} />
                         <span className="text-sm font-black uppercase tracking-widest">No Recent Sales</span>
                      </div>
                    </td>
                  </tr>
                ) : (
                  recentBookings.map((booking) => (
                    <tr key={booking.id} className="hover:bg-blue-50/30 transition-colors group cursor-pointer">
                      <td className="px-10 py-6">
                        <div className="flex items-center gap-4">
                          <div className="w-10 h-10 rounded-xl bg-gray-100 flex items-center justify-center text-xs font-black text-gray-600 group-hover:bg-white group-hover:shadow-md transition-all">
                            {booking.user?.name?.charAt(0) || 'G'}
                          </div>
                          <div>
                            <div className="text-sm font-black text-gray-900">{booking.user?.name || 'Guest Passenger'}</div>
                            <div className="text-[10px] text-gray-400 font-bold uppercase tracking-tighter">{booking.id.substring(0, 8)}</div>
                          </div>
                        </div>
                      </td>
                      <td className="px-10 py-6">
                        <div className="flex flex-col">
                          <span className="text-sm font-black text-gray-900 flex items-center gap-2">
                            {booking.trip_schedules?.origin_port?.code}
                            <ArrowRight className="w-3 h-3 text-blue-500" />
                            {booking.trip_schedules?.destination_port?.code}
                          </span>
                          <span className="text-[10px] text-gray-400 font-bold uppercase tracking-widest mt-1">{booking.trip_schedules?.ships?.name}</span>
                        </div>
                      </td>
                      <td className="px-10 py-6">
                        <span className="text-base font-black text-gray-900">₱{booking.total_price.toLocaleString()}</span>
                      </td>
                      <td className="px-10 py-6 text-center">
                        <span className="px-4 py-2 bg-emerald-50 text-emerald-600 text-[10px] font-black uppercase rounded-xl border border-emerald-100">Paid</span>
                      </td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
        </div>

        {/* Vessel Monitoring */}
        <div className="space-y-8">
          <div className="bg-gray-900 rounded-[48px] p-10 text-white shadow-2xl shadow-gray-900/40 relative overflow-hidden group">
            <div className="absolute -right-10 -top-10 w-48 h-48 bg-blue-600 rounded-full blur-[80px] opacity-30 group-hover:opacity-50 transition-opacity"></div>

            <div className="relative z-10 flex items-center justify-between">
              <div>
                <h3 className="text-2xl font-black tracking-tight">Vessel Monitor</h3>
                <p className="text-gray-400 text-xs font-bold uppercase tracking-widest mt-1">Fleet Deployment</p>
              </div>
              <Map className="w-8 h-8 text-blue-500" />
            </div>

            <div className="mt-12 space-y-8 relative z-10">
              {vesselStatuses.length === 0 ? (
                <p className="text-gray-500 italic text-sm">No vessels registered</p>
              ) : (
                vesselStatuses.map(v => (
                  <div key={v.name} className="flex items-center justify-between group/vessel">
                    <div className="flex items-center gap-4">
                       <div className={`w-3 h-3 rounded-full ${v.status === 'On Route' ? 'bg-green-500 animate-pulse shadow-[0_0_12px_rgba(34,197,94,0.6)]' : 'bg-gray-600'}`}></div>
                       <div>
                          <span className="text-sm font-black block group-hover/vessel:text-blue-400 transition-colors">{v.name}</span>
                          <span className="text-[10px] text-gray-500 font-bold uppercase">{v.location}</span>
                       </div>
                    </div>
                    <span className={`text-[9px] font-black px-2 py-1 rounded-md uppercase tracking-widest ${
                      v.status === 'On Route' ? 'bg-green-500/10 text-green-500' : 'bg-white/5 text-gray-500'
                    }`}>
                      {v.status}
                    </span>
                  </div>
                ))
              )}
            </div>

            <Link to="/ships" className="block w-full mt-12 py-5 bg-white/5 hover:bg-white/10 transition-all rounded-3xl text-[10px] font-black uppercase tracking-[0.3em] text-center border border-white/10">
              Manage Fleet
            </Link>
          </div>

          <div className="bg-gradient-to-br from-blue-600 to-indigo-800 rounded-[48px] p-10 text-white shadow-2xl shadow-blue-200">
            <h3 className="text-xl font-black tracking-tight">System Status</h3>
            <div className="mt-8 grid grid-cols-2 gap-4">
              <div className="bg-white/10 backdrop-blur-md p-6 rounded-3xl border border-white/10">
                <div className="text-[10px] font-black text-white/60 uppercase tracking-widest">Database</div>
                <div className="text-2xl font-black mt-1">Online</div>
              </div>
              <div className="bg-white/10 backdrop-blur-md p-6 rounded-3xl border border-white/10">
                <div className="text-[10px] font-black text-white/60 uppercase tracking-widest">Uptime</div>
                <div className="text-2xl font-black mt-1">99.9%</div>
              </div>
            </div>
            <div className="mt-8 flex items-center gap-3 text-xs font-bold text-white/80 px-2">
               <div className="w-2 h-2 rounded-full bg-green-400"></div>
               All systems operational
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
