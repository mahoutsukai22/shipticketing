import { createClient } from '@supabase/supabase-js';

const supabaseUrl = 'https://jkmpjhdjupmxutygnkhs.supabase.co';
const supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImprbXBqaGRqdXBteHV0eWdua2hzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYzNTk4MzQsImV4cCI6MjA5MTkzNTgzNH0.haz3VUdEBcbaOBMojjt5uup4Dfba0EwVXfYd8s99JDE';

export const supabase = createClient(supabaseUrl, supabaseAnonKey);

export interface Port {
  id: string;
  name: string;
  city: string;
  code: string;
  country: string;
  created_at: string;
}

export interface ShipCategory {
  id: string;
  name: string;
  icon_name: string;
}

export interface Ship {
  id: string;
  name: string;
  code: string;
  description: string;
  image_url: string | null;
  category_id: string | null;
  categories: ShipCategory | null;
  created_at: string;
}

export interface Schedule {
  id: string;
  origin_port_id: string;
  destination_port_id: string;
  vessel_id: string;
  departure_time: string;
  arrival_time: string;
  price: number;
  total_seats: number;
  available_seats: number;
  origin_port: Port | null;
  destination_port: Port | null;
  ships: Ship | null;
}

export interface Booking {
  id: string;
  user_id: string;
  schedule_id: string;
  total_price: number;
  created_at: string;
  booking_seats: { seat_number: string }[];
  trip_schedules: Schedule | null;
}

export interface Seat {
  id: number;
  schedule_id: string;
  seat_number: string;
  is_booked: boolean;
}

export interface User {
  id: number;
  name: string | null;
  email: string | null;
  password: string | null;
  is_admin: boolean | null;
  status: string | null;
  created_at: string | null;
  profile_url: string | null;
  auth_id: string | null;
  updated_at: string | null;
  settings: {
    language: string;
    dark_mode: boolean;
    notifications_enabled: boolean;
  } | null;
}