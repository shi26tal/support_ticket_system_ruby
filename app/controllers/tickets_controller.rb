class TicketsController < ApplicationController
  # ko ho timi bhanera yesley thaha hunxa
  before_action :authenticate_user!
end
