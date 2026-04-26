import { useEffect, useState } from 'react';
import { supabase, Booking, Schedule } from '../lib/supabase';
import {
  Search,
  ChevronLeft,
  ChevronRight,
  Trash2,
  Eye,
  MapPin,
  Calendar,
  Clock,
  CreditCard,
  User as UserIcon,
  CheckCircle2,
  XCircle,
  RefreshCw,
  Navigation,
  Anchor,
  ShieldCheck,
  Printer,
  ExternalLink
} from 'lucide-react';

interface BookingWithDetails extends Booking {
  user?: { name: string; email: string; profile_url?: string };
  trip_schedules: Schedule & {
    origin_port: { city: string; name: string; code: string };
    destination_port: { city: string; name: string; code: string };
    ships: { name: string; code: string };
  };
}

export default function Bookings() {
  const [bookings, setBookings] = useState<BookingWithDetails[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchQuery, setSearchQuery] = useState('');
  const [page, setPage] = useState(1);
  const [selectedBooking, setSelectedBooking] = useState<BookingWithDetails | null>(null);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [deletingId, setDeletingId] = useState<string | null>(null);
  const pageSize = 8;

  const fetchBookings = async () => {
    setLoading(true);
    try {
      // First, fetch basic bookings without relying on DB relationship cache
      const { data: baseBookings, error: baseError } = await supabase
        .from('bookings')
        .select('*')
        .order('created_at', { ascending: false });

      if (baseError) {
        console.error('Base bookings query error:', baseError);
        throw baseError;
      }

      if (!baseBookings || baseBookings.length === 0) {
        setBookings([]);
        return;
      }

      // Collect ids for batching related lookups
      const bookingIds = baseBookings.map((b: any) => b.id);
      const scheduleIds = Array.from(new Set(baseBookings.map((b: any) => b.schedule_id).filter(Boolean)));
      const userIds = Array.from(new Set(baseBookings.map((b: any) => b.user_id).filter(Boolean)));

      // Fetch booking seats (if table exists)
      let seats: any[] = [];
      try {
        const { data: seatsData, error: seatsError } = await supabase
          .from('booking_seats')
          .select('*')
          .in('booking_id', bookingIds);
        if (seatsError) throw seatsError;
        seats = seatsData || [];
      } catch (e) {
        console.warn('Could not fetch booking_seats, continuing without detailed seats.', e);
      }

      const seatsByBooking: Record<string, any[]> = {};
      seats.forEach((s: any) => {
        seatsByBooking[s.booking_id] = seatsByBooking[s.booking_id] || [];
        seatsByBooking[s.booking_id].push(s);
      });

      // Fetch trip schedules (if table exists)
      let schedules: any[] = [];
      try {
        if (scheduleIds.length > 0) {
          const { data: schedData, error: schedError } = await supabase
            .from('trip_schedules')
            .select('*')
            .in('id', scheduleIds);
          if (schedError) throw schedError;
          schedules = schedData || [];
        }
      } catch (e) {
        console.warn('Could not fetch trip_schedules, using placeholders.', e);
      }

      // Fetch vessels and ports to enrich schedules (best-effort)
      const vesselIds = Array.from(new Set(schedules.map((s: any) => s.vessel_id).filter(Boolean)));
      const portIds = Array.from(new Set(schedules.flatMap((s: any) => [s.origin_port_id, s.destination_port_id]).filter(Boolean)));

      let vessels: any[] = [];
      if (vesselIds.length > 0) {
        try {
          const { data: vData, error: vError } = await supabase.from('vessels').select('*').in('id', vesselIds);
          if (vError) throw vError;
          vessels = vData || [];
        } catch (e) {
          console.warn('Could not fetch vessels.', e);
        }
      }

      let ports: any[] = [];
      if (portIds.length > 0) {
        try {
          const { data: pData, error: pError } = await supabase.from('ports').select('*').in('id', portIds);
          if (pError) throw pError;
          ports = pData || [];
        } catch (e) {
          console.warn('Could not fetch ports.', e);
        }
      }

      const scheduleMap: Record<string, any> = {};
      schedules.forEach((s: any) => {
        scheduleMap[s.id] = {
          ...s,
          origin_port: ports.find((p: any) => p.id === s.origin_port_id) || { city: 'Unknown', name: 'Unknown', code: 'UNK' },
          destination_port: ports.find((p: any) => p.id === s.destination_port_id) || { city: 'Unknown', name: 'Unknown', code: 'UNK' },
          ships: vessels.find((v: any) => v.id === s.vessel_id) || { name: 'Unknown', code: 'UNK' }
        };
      });

      // Try to fetch users table if it exists. If it doesn't, we'll fall back to guest defaults.
      const usersMap: Record<string, any> = {};
      if (userIds.length > 0) {
        try {
          const { data: usersData, error: usersError } = await supabase
            .from('users')
            .select('id, name, email, profile_url')
            .in('id', userIds);
          if (usersError) throw usersError;
          (usersData || []).forEach((u: any) => { usersMap[u.id] = u; });
        } catch (e) {
          console.warn('Could not fetch users table (maybe not set up). Defaulting to guest users.', e);
        }
      }

      // Compose final bookings
      const bookingsWithDetails = (baseBookings || []).map((b: any) => ({
        ...b,
        booking_seats: seatsByBooking[b.id] || [],
        user: usersMap[b.user_id] || { name: 'Guest User', email: 'N/A', profile_url: undefined },
        trip_schedules: scheduleMap[b.schedule_id] || ({ id: b.schedule_id, origin_port: { city: 'Unknown', name: 'Unknown', code: 'UNK' }, destination_port: { city: 'Unknown', name: 'Unknown', code: 'UNK' }, ships: { name: 'Unknown', code: 'UNK' } } as any)
      }));

      console.log(`Fetched ${bookingsWithDetails.length} bookings (basic mode)`);
      setBookings(bookingsWithDetails as BookingWithDetails[]);
    } catch (err) {
      console.error('Fetch error:', err);
      alert('Failed to fetch bookings. Check console for details.');
      setBookings([]);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchBookings();

    // Subscribe to real-time changes
    const channel = supabase
      .channel('schema-db-changes')
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'bookings'
        },
        () => {
          console.log('Real-time change detected, refreshing...');
          fetchBookings();
        }
      )
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, []);

  const filteredBookings = bookings.filter((booking) => {
    const query = searchQuery.toLowerCase();
    const schedule = booking.trip_schedules;
    const userName = booking.user?.name?.toLowerCase() || '';
    const userEmail = booking.user?.email?.toLowerCase() || '';
    const vesselName = schedule?.ships?.name?.toLowerCase() || '';

    return (
      booking.id.toLowerCase().includes(query) ||
      userName.includes(query) ||
      userEmail.includes(query) ||
      schedule?.origin_port?.city?.toLowerCase().includes(query) ||
      schedule?.destination_port?.city?.toLowerCase().includes(query) ||
      vesselName.includes(query)
    );
  });

  const paginatedBookings = filteredBookings.slice(
    (page - 1) * pageSize,
    page * pageSize
  );

  const totalPages = Math.ceil(filteredBookings.length / pageSize);

  const handleDelete = async (id: string) => {
    if (!confirm('Proceed to cancel this reservation and release all associated seats?')) return;
    
    setDeletingId(id);
    try {
      const bookingToDelete = bookings.find(b => b.id === id);
      if (!bookingToDelete) return;

      const scheduleId = bookingToDelete.schedule_id;
      const seatNumbers = bookingToDelete.booking_seats?.map(s => s.seat_number) || [];

      // 1. Release individual seats in the seats table
      if (seatNumbers.length > 0) {
        const { error: seatError } = await supabase
          .from('seats')
          .update({ is_booked: false })
          .match({ schedule_id: scheduleId })
          .in('seat_number', seatNumbers);

        if (seatError) throw seatError;
      }

      // 2. Delete booking seats associations
      await supabase.from('booking_seats').delete().eq('booking_id', id);

      // 3. Delete the booking record
      const { error: bookingError } = await supabase.from('bookings').delete().eq('id', id);
      if (bookingError) throw bookingError;

      // 4. Recalculate and update available_seats count for the trip schedule
      const { count: bookedCount } = await supabase
        .from('seats')
        .select('*', { count: 'exact', head: true })
        .eq('schedule_id', scheduleId)
        .eq('is_booked', true);

      const totalCapacity = bookingToDelete.trip_schedules?.total_seats || 40;
      const newAvailable = totalCapacity - (bookedCount || 0);

      await supabase
        .from('trip_schedules')
        .update({ available_seats: newAvailable })
        .eq('id', scheduleId);

      setBookings(prev => prev.filter((b) => b.id !== id));
      setIsModalOpen(false);
    } catch (err) {
      console.error('Delete error:', err);
      alert('Action failed: Database constraints or permission issues.');
    } finally {
      setDeletingId(null);
    }
  };

  if (loading && bookings.length === 0) {
    return (
      <div className="flex items-center justify-center h-screen bg-gray-50">
        <div className="flex flex-col items-center gap-4">
          <div className="relative">
            <div className="w-16 h-16 border-4 border-blue-100 border-t-blue-600 rounded-full animate-spin"></div>
            <Anchor className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 w-6 h-6 text-blue-600" />
          </div>
          <span className="text-gray-500 font-black tracking-widest uppercase text-xs">Accessing Reservation Database...</span>
        </div>
      </div>
    );
  }

  return (
    <div className="p-4 sm:p-8 space-y-10 bg-gray-50 min-h-screen print:bg-white print:p-0">
      <style dangerouslySetInnerHTML={{ __html: `
        @media print {
          body * { visibility: hidden; }
          .print-modal, .print-modal * { visibility: visible; }
          .print-modal {
            position: fixed;
            left: 0;
            top: 0;
            width: 100%;
            margin: 0;
            padding: 0;
            background: white !important;
          }
          .no-print { display: none !important; }
        }
      `}} />

      {/* Header Section */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-6 print:hidden">
        <div>
          <h2 className="text-4xl font-black text-gray-900 tracking-tight">Booking Ledger</h2>
          <p className="text-gray-500 mt-1 font-medium flex items-center gap-2">
            <ShieldCheck className="w-4 h-4 text-emerald-500" />
            Comprehensive manifest of all ticketed passengers
          </p>
        </div>
        <button
          onClick={fetchBookings}
          className="group p-4 bg-white border-2 border-gray-100 rounded-3xl hover:border-blue-500 hover:shadow-xl transition-all active:scale-95"
        >
           <RefreshCw className={`w-6 h-6 text-gray-600 group-hover:text-blue-600 ${loading ? 'animate-spin' : ''}`} />
        </button>
      </div>

      {/* Search Bar */}
      <div className="relative group max-w-2xl print:hidden">
        <Search className="absolute left-5 top-1/2 -translate-y-1/2 w-6 h-6 text-gray-400 group-focus-within:text-blue-500 transition-colors" />
        <input
          type="text"
          placeholder="Filter by passenger name, destination, or vessel code..."
          value={searchQuery}
          onChange={(e) => { setSearchQuery(e.target.value); setPage(1); }}
          className="w-full pl-14 pr-6 py-5 rounded-[28px] bg-white border-2 border-transparent focus:border-blue-500 focus:ring-0 outline-none transition-all shadow-xl shadow-gray-200/50 text-gray-700 font-medium placeholder:text-gray-300"
        />
      </div>

      {/* Main Table Container */}
      <div className="bg-white rounded-[48px] shadow-2xl shadow-gray-200/50 border border-gray-50 overflow-hidden print:shadow-none print:border-none">
        <div className="overflow-x-auto">
              <table className="w-full">
            <thead>
              <tr className="bg-gray-50/50 border-b border-gray-50">
                <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Manifest Participant</th>
                <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Voyage Route</th>
                <th className="px-10 py-6 text-center text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Seat Assignment</th>
                <th className="px-10 py-6 text-left text-[10px] font-black text-gray-400 uppercase tracking-[0.3em]">Gross Revenue</th>
                <th className="px-10 py-6 text-right text-[10px] font-black text-gray-400 uppercase tracking-[0.3em] print:hidden">Governance</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-50">
              {filteredBookings.length === 0 ? (
                <tr>
                  <td colSpan={5} className="px-10 py-32 text-center">
                    <div className="flex flex-col items-center gap-4 opacity-20">
                      <Anchor size={64} />
                      <span className="text-lg font-black uppercase tracking-widest">No matching records found</span>
                    </div>
                  </td>
                </tr>
              ) : (
                paginatedBookings.map((booking) => (
                  <tr key={booking.id} className="hover:bg-blue-50/30 transition-all cursor-pointer group" onClick={() => { setSelectedBooking(booking); setIsModalOpen(true); }}>
                    <td className="px-10 py-7">
                      <div className="flex items-center gap-5">
                         {booking.user?.profile_url ? (
                           <img src={booking.user.profile_url} alt="" className="w-14 h-14 rounded-2xl object-cover border border-gray-100 group-hover:scale-110 transition-transform" />
                         ) : (
                           <div className="w-14 h-14 rounded-2xl bg-gradient-to-br from-blue-50 to-blue-100 flex items-center justify-center text-blue-600 font-black text-xl shadow-sm border border-blue-200/50 group-hover:scale-110 transition-transform">
                              {booking.user?.name?.charAt(0) || 'G'}
                           </div>
                         )}
                         <div>
                            <div className="font-black text-gray-900 group-hover:text-blue-600 transition-colors">{booking.user?.name || 'Guest User'}</div>
                            <div className="text-[10px] text-gray-400 font-black uppercase tracking-widest mt-0.5">{booking.user?.email || 'OFFLINE REGISTRATION'}</div>
                         </div>
                      </div>
                    </td>
                    <td className="px-10 py-7">
                      <div className="flex flex-col">
                        <div className="flex items-center gap-2 font-black text-gray-900">
                          {booking.trip_schedules?.origin_port?.code}
                          <Navigation className="w-3 h-3 text-blue-500 rotate-90" />
                          {booking.trip_schedules?.destination_port?.code}
                        </div>
                        <span className="text-[10px] text-gray-400 font-bold uppercase tracking-widest mt-1">{booking.trip_schedules?.ships?.name}</span>
                      </div>
                    </td>
                    <td className="px-10 py-7 text-center">
                      <div className="flex flex-wrap justify-center gap-1.5 max-w-[120px] mx-auto">
                        {booking.booking_seats?.map((s) => (
                          <span key={s.seat_number} className="px-2 py-1 bg-gray-900 text-white rounded-lg text-[10px] font-black border border-gray-800 uppercase shadow-sm">
                            {s.seat_number}
                          </span>
                        ))}
                      </div>
                    </td>
                    <td className="px-10 py-7">
                      <div className="flex flex-col">
                         <span className="text-xl font-black text-gray-900">₱{booking.total_price.toLocaleString()}</span>
                         <span className="text-[9px] text-emerald-600 font-black uppercase flex items-center gap-1 mt-0.5">
                            <CheckCircle2 className="w-3 h-3" /> Paid & Issued
                         </span>
                      </div>
                    </td>
                    <td className="px-10 py-7 text-right print:hidden">
                      <div className="flex justify-end gap-3" onClick={(e) => e.stopPropagation()}>
                        <button onClick={() => { setSelectedBooking(booking); setIsModalOpen(true); }} className="p-4 text-gray-400 hover:text-blue-600 hover:bg-white rounded-2xl hover:shadow-lg transition-all"><Eye className="w-6 h-6" /></button>
                        <button
                          onClick={() => handleDelete(booking.id)}
                          disabled={deletingId === booking.id}
                          className="p-4 text-gray-400 hover:text-red-600 hover:bg-white rounded-2xl hover:shadow-lg transition-all"
                        >
                          {deletingId === booking.id ? <RefreshCw className="w-6 h-6 animate-spin" /> : <Trash2 className="w-6 h-6" />}
                        </button>
                      </div>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>

        {/* Pagination Section */}
        {totalPages > 1 && (
          <div className="flex items-center justify-between px-10 py-8 border-t border-gray-50 bg-gray-50/30 print:hidden">
            <p className="text-[10px] font-black text-gray-400 uppercase tracking-[0.2em]">Manifest Batch {page} of {totalPages}</p>
            <div className="flex gap-4">
              <button
                onClick={() => setPage(Math.max(1, page - 1))}
                disabled={page === 1}
                className="p-4 rounded-2xl bg-white border-2 border-gray-100 hover:border-blue-500 hover:text-blue-600 disabled:opacity-20 transition-all shadow-sm active:scale-90"
              >
                <ChevronLeft className="w-6 h-6" />
              </button>
              <button
                onClick={() => setPage(Math.min(totalPages, page + 1))}
                disabled={page === totalPages}
                className="p-4 rounded-2xl bg-white border-2 border-gray-100 hover:border-blue-500 hover:text-blue-600 disabled:opacity-20 transition-all shadow-sm active:scale-90"
              >
                <ChevronRight className="w-6 h-6" />
              </button>
            </div>
          </div>
        )}
      </div>

      {/* Boarding Pass Modal */}
      {isModalOpen && selectedBooking && (
        <div className="fixed inset-0 bg-gray-900/80 backdrop-blur-xl flex items-center justify-center z-50 p-6 print:static print:bg-white print:p-0">
           <div className="bg-white rounded-[56px] w-full max-w-2xl overflow-hidden shadow-3xl animate-in zoom-in duration-300 relative border border-white/20 print:shadow-none print:border-none print:rounded-none print-modal">
              <div className="bg-gradient-to-br from-blue-600 to-blue-800 p-12 text-white relative print:from-white print:to-white print:text-black print:border-b-2 print:border-gray-100 print:bg-none">
                 <button onClick={() => setIsModalOpen(false)} className="absolute top-10 right-10 p-2 hover:bg-white/10 rounded-full transition-colors print:hidden"><XCircle className="w-10 h-10" /></button>
                 <div className="flex items-end justify-between">
                    <div>
                       <span className="text-[10px] font-black uppercase tracking-[0.4em] opacity-60">Boarding Certificate</span>
                       <h3 className="text-5xl font-black mt-3 tracking-tighter uppercase italic">{selectedBooking.id.substring(0, 8)}</h3>
                    </div>
                    <div className="text-right">
                       <div className="text-4xl font-black">{selectedBooking.trip_schedules?.origin_port?.code}</div>
                       <div className="text-[10px] font-black opacity-50 uppercase tracking-widest">{selectedBooking.trip_schedules?.origin_port?.city}</div>
                    </div>
                 </div>
                 <div className="absolute right-32 top-10 opacity-10 print:hidden"><Anchor size={80} /></div>
              </div>

              <div className="p-12 space-y-12 bg-white relative">
                 <div className="grid grid-cols-2 gap-16">
                    <div className="space-y-8">
                       <div>
                          <label className="text-[10px] font-black text-gray-300 uppercase tracking-[0.2em] flex items-center gap-2"><UserIcon className="w-3 h-3" /> Principal Passenger</label>
                          <div className="font-black text-gray-900 text-2xl mt-1.5">{selectedBooking.user?.name || 'Registered Guest'}</div>
                          <div className="text-xs text-gray-400 font-bold mt-0.5">{selectedBooking.user?.email || 'N/A'}</div>
                       </div>
                       <div>
                          <label className="text-[10px] font-black text-gray-300 uppercase tracking-[0.2em] flex items-center gap-2"><Calendar className="w-3 h-3" /> Scheduled Departure</label>
                          <div className="font-black text-gray-900 text-xl mt-1.5">
                             {new Date(selectedBooking.trip_schedules?.departure_time).toLocaleDateString([], { weekday: 'short', month: 'long', day: 'numeric', year: 'numeric' })}
                          </div>
                          <div className="text-sm text-blue-600 font-black flex items-center gap-1 mt-1">
                            <Clock className="w-3 h-3" /> {new Date(selectedBooking.trip_schedules?.departure_time).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                          </div>
                       </div>
                    </div>
                    <div className="space-y-8 text-right lg:text-left">
                       <div>
                          <label className="text-[10px] font-black text-gray-300 uppercase tracking-[0.2em] flex items-center gap-2"><Anchor className="w-3 h-3" /> Operational Vessel</label>
                          <div className="font-black text-gray-900 text-xl mt-1.5">{selectedBooking.trip_schedules?.ships?.name}</div>
                          <div className="text-xs text-gray-400 font-bold mt-0.5">REG CODE: {selectedBooking.trip_schedules?.ships?.code}</div>
                       </div>
                       <div>
                          <label className="text-[10px] font-black text-gray-300 uppercase tracking-[0.2em] flex items-center gap-2"><CreditCard className="w-3 h-3" /> Transaction Value</label>
                          <div className="font-black text-gray-900 text-4xl mt-1.5 tracking-tighter">₱{selectedBooking.total_price.toLocaleString()}</div>
                       </div>
                    </div>
                 </div>

                 <div className="pt-8 border-t border-dashed border-gray-100">
                    <label className="text-[10px] font-black text-gray-300 uppercase tracking-[0.2em]">Inventory Assignments</label>
                    <div className="flex flex-wrap gap-4 mt-5">
                       {selectedBooking.booking_seats?.map(s => (
                          <div key={s.seat_number} className="w-16 h-16 rounded-[20px] border-2 border-blue-50 flex items-center justify-center font-black text-blue-600 bg-blue-50/30 text-lg shadow-inner print:border-gray-200">
                            {s.seat_number}
                          </div>
                       ))}
                    </div>
                 </div>
              </div>

              <div className="p-12 pt-0 bg-white flex gap-5 print:hidden">
                 <button
                  onClick={() => handleDelete(selectedBooking.id)}
                  disabled={deletingId === selectedBooking.id}
                  className="flex-1 py-6 bg-red-50 text-red-600 font-black rounded-3xl hover:bg-red-100 transition-all flex items-center justify-center gap-3 uppercase text-[10px] tracking-[0.3em] disabled:opacity-50"
                 >
                   {deletingId === selectedBooking.id ? <RefreshCw className="w-4 h-4 animate-spin" /> : <Trash2 className="w-4 h-4" />} Void Ticket
                 </button>
                 <button onClick={() => window.print()} className="flex-1 py-6 bg-blue-50 text-blue-600 font-black rounded-3xl hover:bg-blue-100 transition-all flex items-center justify-center gap-3 uppercase text-[10px] tracking-[0.3em]">
                   <Printer className="w-4 h-4" /> Print Pass
                 </button>
                 <button onClick={() => setIsModalOpen(false)} className="flex-1 py-6 bg-gray-900 text-white font-black rounded-3xl hover:bg-black transition-all uppercase text-[10px] tracking-[0.3em] shadow-2xl shadow-gray-200">Close</button>
              </div>

              <div className="absolute bottom-32 left-0 w-full flex justify-between px-2 opacity-10 pointer-events-none print:hidden">
                {[...Array(20)].map((_, i) => <div key={i} className="w-2 h-2 rounded-full bg-gray-400"></div>)}
              </div>
           </div>
        </div>
      )}
    </div>
  );
}
