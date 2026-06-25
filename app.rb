# json_pure is loaded first and on purpose: it shadows the platform 'json'
# gem's C extension with a pure-Ruby implementation, which keeps this app
# portable on hosts where native gem extensions can't load (e.g. locked-down
# Windows machines without a C toolchain).
gem 'json_pure'
require 'json'
require 'sinatra'
require 'sinatra/reloader' if development?
require 'date'
require 'cgi'

RATES = JSON.parse(File.read(File.join(__dir__, 'data', 'rates.json')))

set :public_folder, File.join(__dir__, 'public')

helpers do
  def find_property(id)
    RATES['properties'].find { |p| p['id'] == id }
  end

  def find_room(property, id)
    property['rooms'].find { |r| r['id'] == id }
  end

  # Returns [season_key, season_label, multiplier] for a given check-in date.
  def season_for(date)
    RATES['seasons'].each do |key, season|
      next unless season['months'].include?(date.month)

      label = case key
              when 'peak' then 'Peak Season'
              when 'high' then 'High Season'
              else 'Off Season'
              end
      return [key, label, season['multiplier']]
    end
    ['off', 'Off Season', RATES['seasons']['off']['multiplier']]
  end

  def format_pkr(amount)
    amount.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\1,').reverse
  end

  def whatsapp_link(property, room, checkin, checkout, nights, guests, total)
    message = <<~MSG
      Hello! I'd like to inquire about a booking at #{property['name']}.
      Room: #{room['name']}
      Check-in: #{checkin}  Check-out: #{checkout}
      Nights: #{nights}  Guests: #{guests}
      Quoted Rate: PKR #{total} (seasonal rate)
      Please confirm availability.
    MSG
    "https://wa.me/#{property['whatsapp']}?text=#{CGI.escape(message.strip)}"
  end
end

get '/' do
  @properties = RATES['properties']
  erb :index
end

post '/calculate' do
  property = find_property(params[:property_id])
  halt 400, 'Unknown property' unless property

  room = find_room(property, params[:room_id])
  halt 400, 'Unknown room type' unless room

  checkin = Date.parse(params[:checkin])
  checkout = Date.parse(params[:checkout])
  nights = (checkout - checkin).to_i
  halt 400, 'Check-out must be after check-in' if nights < RATES['min_nights']

  guests = params[:guests].to_i
  guests = 1 if guests < 1

  season_key, season_label, multiplier = season_for(checkin)

  base = (room['base_price'] * nights * multiplier).round
  extra_guests = [guests - 2, 0].max
  extra = extra_guests * RATES['extra_guest_charge'] * nights
  total = base + extra

  @property = property
  @room = room
  @checkin = checkin
  @checkout = checkout
  @nights = nights
  @guests = guests
  @season_label = season_label
  @base = base
  @extra = extra
  @total = total
  @whatsapp_url = whatsapp_link(property, room, checkin, checkout, nights, guests, total)

  erb :result
rescue ArgumentError
  halt 400, 'Invalid date'
end
